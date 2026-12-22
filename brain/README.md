# Brain
`windows_predict_loop.sh` reads current thresholds and runs `predict_once.sh` (Bash/AWK). It compares two recent 3-sample averages and predicts the time to a CPU, memory or disk warning within 30 minutes. A prediction is conditional, not guaranteed.
