package route

import (
	"encoding/json"
	"fmt"
	"net/http"
	"strconv"
)

const (
	defaultItemCount = 1000
	maxItemCount     = 10_000
	unitPrice        = 1.5
)

type item struct {
	ID    int      `json:"id"`
	Name  string   `json:"name"`
	Price float64  `json:"price"`
	Tags  []string `json:"tags"`
}

func parseItemCount(r *http.Request) int {
	count, err := strconv.Atoi(r.URL.Query().Get("n"))
	if err != nil || count < 1 || count > maxItemCount {
		return defaultItemCount
	}
	return count
}

func GET(w http.ResponseWriter, r *http.Request) {
	itemCount := parseItemCount(r)
	items := make([]item, 0, itemCount)
	for i := 0; i < itemCount; i++ {
		items = append(items, item{
			ID:    i,
			Name:  fmt.Sprintf("item-%d", i),
			Price: float64(i) * unitPrice,
			Tags:  []string{"next", "bench", fmt.Sprintf("tag-%d", i%10)},
		})
	}
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string][]item{"items": items})
}
