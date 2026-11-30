if [ "$WALLPAPER_SCHEDULE_ENABLED" = true ]; then
  case "$(date +%H)" in
    05|06|07|08|09|10)
      active_preset="$WALLPAPER_MORNING_PRESET"
      ;;
    11|12|13|14|15)
      active_preset="$WALLPAPER_DAY_PRESET"
      ;;
    16|17|18)
      active_preset="$WALLPAPER_EVENING_PRESET"
      ;;
    19|20|21|22|23|00|01)
      active_preset="$WALLPAPER_NIGHT_PRESET"
      ;;
    02|03|04)
      active_preset="$WALLPAPER_MIDNIGHT_PRESET"
      ;;
  esac
else
  active_preset=$WALLPAPER_ACTIVE_PRESET
fi

"$WALLPAPER_PRESET" "$active_preset"
exec "$WALLPAPER_WORKSHOP" restore-random
