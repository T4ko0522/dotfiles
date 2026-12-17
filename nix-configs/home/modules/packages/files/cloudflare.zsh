{
  IFS= read -r CLOUDFLARE_ACCOUNT_ID
  IFS= read -r CLOUDFLARE_API_TOKEN
} < "$credentials"

export CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_API_TOKEN
exec "$commandPath" "$@"
