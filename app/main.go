package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"
)

type InfoResponse struct {
	Cloud     string `json:"cloud"`
	Region    string `json:"region"`
	Timestamp string `json:"timestamp"`
}

type HealthResponse struct {
	Status string `json:"status"`
}

func main() {
	cloud := os.Getenv("CLOUD_PROVIDER")
	if cloud == "" {
		cloud = "unknown"
	}
	region := os.Getenv("CLOUD_REGION")
	if region == "" {
		region = "unknown"
	}

	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(InfoResponse{
			Cloud:     cloud,
			Region:    region,
			Timestamp: time.Now().UTC().Format(time.RFC3339),
		})
	})

	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(HealthResponse{Status: "healthy"})
	})

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf("Starting server on :%s (cloud=%s, region=%s)", port, cloud, region)
	log.Fatal(http.ListenAndServe(":"+port, nil))
}
