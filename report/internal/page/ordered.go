package page

import (
	"bytes"
	"encoding/json"
)

// Ordered is a JSON object that keeps the order of its keys (as the files it comes from).
type Ordered[V any] struct {
	keys   []string
	values map[string]V
}

// Get returns the value of key k.
func (o *Ordered[V]) Get(k string) (V, bool) {
	v, ok := o.values[k]
	return v, ok
}

// Set sets key k, appended if new.
func (o *Ordered[V]) Set(k string, v V) {
	if o.values == nil {
		o.values = map[string]V{}
	}
	if _, ok := o.values[k]; !ok {
		o.keys = append(o.keys, k)
	}
	o.values[k] = v
}

// Keys returns the keys in order.
func (o *Ordered[V]) Keys() []string { return o.keys }

// MarshalJSON writes the object with its keys in order.
func (o Ordered[V]) MarshalJSON() ([]byte, error) {
	var b bytes.Buffer
	b.WriteByte('{')
	for i, k := range o.keys {
		if i > 0 {
			b.WriteByte(',')
		}
		kj, _ := json.Marshal(k)
		vj, err := json.Marshal(o.values[k])
		if err != nil {
			return nil, err
		}
		b.Write(kj)
		b.WriteByte(':')
		b.Write(vj)
	}
	b.WriteByte('}')
	return b.Bytes(), nil
}
