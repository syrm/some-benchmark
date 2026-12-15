package main

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"time"
)

// release is the latest version of a toolchain at its official source: the version, the URL of
// the Linux x86-64 binary archive, and the checksum its project publishes for it.
type release struct {
	Version string
	URL     string
	Algo    string // sha256 or sha512
	Digest  string // hexadecimal
}

// tool is a toolchain pinned in toolchains.json.
type tool struct {
	Key, Name string
	Latest    func() (release, error)
}

// tools are the toolchains, in the order of toolchains.json.
var tools = []tool{
	{"llvm", "C (clang, OpenMP) et LLVM de Tenor", latestLLVM},
	{"rust", "Rust (rustc, cargo)", latestRust},
	{"zig", "Zig", latestZig},
	{"nim", "Nim", latestNim},
	{"go", "Go", latestGo},
	{"jdk", "Java (OpenJDK)", latestJDK},
	{"maven", "Maven", latestMaven},
	{"dotnet", "C# (SDK .NET)", latestDotnet},
	{"hyperfine", "hyperfine", latestHyperfine},
}

var client = &http.Client{Timeout: 60 * time.Second}

// get returns the body of url.
func get(url string) (string, error) {
	req, err := http.NewRequest("GET", url, nil)
	if err != nil {
		return "", err
	}
	req.Header.Set("User-Agent", "benchmark-toolchains")
	resp, err := client.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("%s: %s", url, resp.Status)
	}
	b, err := io.ReadAll(resp.Body)
	return string(b), err
}

func getJSON(url string, v any) error {
	body, err := get(url)
	if err != nil {
		return err
	}
	if err := json.Unmarshal([]byte(body), v); err != nil {
		return fmt.Errorf("%s: %v", url, err)
	}
	return nil
}

// firstWord is the first word of the checksum file at url ("HEX  FILE").
func firstWord(url string) (string, error) {
	body, err := get(url)
	if err != nil {
		return "", err
	}
	f := strings.Fields(body)
	if len(f) == 0 {
		return "", fmt.Errorf("%s: empty", url)
	}
	return f[0], nil
}

var digits = regexp.MustCompile(`\d+`)

// compareVersions compares two versions number by number (1.10 after 1.9).
func compareVersions(a, b string) int {
	key := func(v string) []int {
		var k []int
		for _, d := range digits.FindAllString(v, -1) {
			n, _ := strconv.Atoi(d)
			k = append(k, n)
		}
		return k
	}
	return slices.Compare(key(a), key(b))
}

// newest is the highest of versions.
func newest(versions []string) string {
	return slices.MaxFunc(versions, compareVersions)
}

// githubLatest is the latest release of a GitHub repository: its tag and the asset whose name
// matches asset, with the SHA-256 GitHub computes for it.
func githubLatest(repo string, asset *regexp.Regexp) (tag string, r release, err error) {
	var rel struct {
		Tag    string `json:"tag_name"`
		Assets []struct {
			Name, Digest string
			URL          string `json:"browser_download_url"`
		} `json:"assets"`
	}
	if err := getJSON("https://api.github.com/repos/"+repo+"/releases/latest", &rel); err != nil {
		return "", r, err
	}
	for _, a := range rel.Assets {
		if d, ok := strings.CutPrefix(a.Digest, "sha256:"); ok && asset.MatchString(a.Name) {
			return rel.Tag, release{URL: a.URL, Algo: "sha256", Digest: d}, nil
		}
	}
	return "", r, fmt.Errorf("%s: no asset %s with a digest in release %s", repo, asset, rel.Tag)
}

func latestLLVM() (release, error) {
	tag, r, err := githubLatest("llvm/llvm-project", regexp.MustCompile(`^LLVM-[\d.]+-Linux-X64\.tar\.xz$`))
	r.Version = strings.TrimPrefix(tag, "llvmorg-")
	return r, err
}

func latestHyperfine() (release, error) {
	tag, r, err := githubLatest("sharkdp/hyperfine", regexp.MustCompile(`x86_64-unknown-linux-musl\.tar\.gz$`))
	r.Version = strings.TrimPrefix(tag, "v")
	return r, err
}

var rustVersion = regexp.MustCompile(`(?m)^\[pkg\.rust\]\nversion = "([\d.]+) `)

func latestRust() (release, error) {
	toml, err := get("https://static.rust-lang.org/dist/channel-rust-stable.toml")
	if err != nil {
		return release{}, err
	}
	m := rustVersion.FindStringSubmatch(toml)
	if m == nil {
		return release{}, fmt.Errorf("rust: no version in channel-rust-stable.toml")
	}
	url := "https://static.rust-lang.org/dist/rust-" + m[1] + "-x86_64-unknown-linux-gnu.tar.gz"
	d, err := firstWord(url + ".sha256")
	return release{m[1], url, "sha256", d}, err
}

var semver = regexp.MustCompile(`^\d+\.\d+\.\d+$`)

func latestZig() (release, error) {
	var index map[string]json.RawMessage
	if err := getJSON("https://ziglang.org/download/index.json", &index); err != nil {
		return release{}, err
	}
	var versions []string
	for k := range index {
		if semver.MatchString(k) {
			versions = append(versions, k)
		}
	}
	if len(versions) == 0 {
		return release{}, fmt.Errorf("zig: no release in index.json")
	}
	v := newest(versions)
	// A version maps its targets to archives, next to strings (date, docs...).
	var entries map[string]json.RawMessage
	if err := json.Unmarshal(index[v], &entries); err != nil {
		return release{}, err
	}
	var f struct{ Tarball, Shasum string }
	if err := json.Unmarshal(entries["x86_64-linux"], &f); err != nil || f.Tarball == "" {
		return release{}, fmt.Errorf("zig %s: no x86_64-linux archive", v)
	}
	return release{v, f.Tarball, "sha256", f.Shasum}, nil
}

func latestNim() (release, error) {
	v, err := get("https://nim-lang.org/channels/stable")
	if err != nil {
		return release{}, err
	}
	v = strings.TrimSpace(v)
	url := "https://nim-lang.org/download/nim-" + v + "-linux_x64.tar.xz"
	d, err := firstWord(url + ".sha256")
	return release{v, url, "sha256", d}, err
}

func latestGo() (release, error) {
	var rels []struct {
		Version string
		Files   []struct{ Filename, OS, Arch, Kind, SHA256 string }
	}
	if err := getJSON("https://go.dev/dl/?mode=json", &rels); err != nil {
		return release{}, err
	}
	if len(rels) == 0 {
		return release{}, fmt.Errorf("go: no release")
	}
	rel := rels[0] // the newest stable release first
	for _, f := range rel.Files {
		if f.OS == "linux" && f.Arch == "amd64" && f.Kind == "archive" {
			return release{strings.TrimPrefix(rel.Version, "go"), "https://go.dev/dl/" + f.Filename, "sha256", f.SHA256}, nil
		}
	}
	return release{}, fmt.Errorf("go %s: no linux-amd64 archive", rel.Version)
}

var (
	jdkReady   = regexp.MustCompile(`Ready for use: <a href="/(\d+)/"`)
	jdkArchive = regexp.MustCompile(`https://download\.java\.net/java/GA/[^"]*?_linux-x64_bin\.tar\.gz"`)
	jdkVersion = regexp.MustCompile(`openjdk-([\d.]+)_linux`)
)

func latestJDK() (release, error) {
	home, err := get("https://jdk.java.net/")
	if err != nil {
		return release{}, err
	}
	m := jdkReady.FindStringSubmatch(home)
	if m == nil {
		return release{}, fmt.Errorf("jdk: no \"Ready for use\" release on jdk.java.net")
	}
	page, err := get("https://jdk.java.net/" + m[1] + "/")
	if err != nil {
		return release{}, err
	}
	url := strings.TrimSuffix(jdkArchive.FindString(page), `"`)
	v := jdkVersion.FindStringSubmatch(url)
	if url == "" || v == nil {
		return release{}, fmt.Errorf("jdk %s: no linux-x64 archive", m[1])
	}
	d, err := firstWord(url + ".sha256")
	return release{v[1], url, "sha256", d}, err
}

var mavenVersion = regexp.MustCompile(`<version>(\d+\.\d+\.\d+)</version>`)

func latestMaven() (release, error) {
	meta, err := get("https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/maven-metadata.xml")
	if err != nil {
		return release{}, err
	}
	var versions []string
	for _, m := range mavenVersion.FindAllStringSubmatch(meta, -1) {
		versions = append(versions, m[1])
	}
	if len(versions) == 0 {
		return release{}, fmt.Errorf("maven: no version in maven-metadata.xml")
	}
	v := newest(versions)
	major, _, _ := strings.Cut(v, ".")
	// archive.apache.org keeps every version (the mirrors only the newest).
	url := fmt.Sprintf("https://archive.apache.org/dist/maven/maven-%s/%s/binaries/apache-maven-%s-bin.tar.gz", major, v, v)
	d, err := firstWord(url + ".sha512")
	return release{v, url, "sha512", d}, err
}

func latestDotnet() (release, error) {
	var index struct {
		Channels []struct {
			Version  string `json:"channel-version"`
			Phase    string `json:"support-phase"`
			SDK      string `json:"latest-sdk"`
			Releases string `json:"releases.json"`
		} `json:"releases-index"`
	}
	if err := getJSON("https://builds.dotnet.microsoft.com/dotnet/release-metadata/releases-index.json", &index); err != nil {
		return release{}, err
	}
	best := -1
	for i, c := range index.Channels {
		if (c.Phase == "active" || c.Phase == "maintenance") &&
			(best < 0 || compareVersions(c.Version, index.Channels[best].Version) > 0) {
			best = i
		}
	}
	if best < 0 {
		return release{}, fmt.Errorf(".NET: no supported channel")
	}
	ch := index.Channels[best]
	type sdk struct {
		Version string
		Files   []struct{ Name, URL, Hash string }
	}
	var rels struct {
		Releases []struct {
			SDK  *sdk
			SDKs []sdk
		}
	}
	if err := getJSON(ch.Releases, &rels); err != nil {
		return release{}, err
	}
	for _, rel := range rels.Releases {
		all := rel.SDKs
		if rel.SDK != nil {
			all = append([]sdk{*rel.SDK}, all...)
		}
		for _, s := range all {
			if s.Version != ch.SDK {
				continue
			}
			for _, f := range s.Files {
				if f.Name == "dotnet-sdk-linux-x64.tar.gz" {
					return release{ch.SDK, f.URL, "sha512", f.Hash}, nil
				}
			}
		}
	}
	return release{}, fmt.Errorf(".NET: SDK %s not found in %s", ch.SDK, ch.Releases)
}
