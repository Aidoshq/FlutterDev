#!/usr/bin/env bash
base=https://jsonplaceholder.typicode.com
{
  for path in '/users' '/users/1' '/users/999' '/users?id=3'; do
    printf '\n--- GET %s ---\n' "$path"
    curl -sS --max-time 20 -i "$base$path"
    printf '\n'
  done
  printf '\n--- POST /users ---\n'
  curl -sS --max-time 20 -i -X POST "$base/users" -H 'Content-Type: application/json' -d '{"name":"Practice User","username":"practice","email":"practice@example.com"}'
  printf '\n'
} | tee api_observations.txt
