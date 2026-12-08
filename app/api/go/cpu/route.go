package route

import (
	"encoding/json"
	"net/http"
)

const sieveLimit = 2_000_000

func countPrimes(limit int) int {
	composite := make([]bool, limit+1)
	count := 0
	for i := 2; i <= limit; i++ {
		if composite[i] {
			continue
		}
		count++
		for j := i * i; j <= limit; j += i {
			composite[j] = true
		}
	}
	return count
}

func GET(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]int{"limit": sieveLimit, "primes": countPrimes(sieveLimit)})
}
