name: Keep Render App Alive

on:
  schedule:
    - cron: "*/10 * * * *"   # runs every 10 minutes
  workflow_dispatch:         # allows manual run

jobs:
  health-check:
    runs-on: ubuntu-latest
    steps:
      - name: Check out repo
        uses: actions/checkout@v4

      - name: Run health check
        run: bash scripts/healthcheck.sh https://vehiclev2.onrender.com/
