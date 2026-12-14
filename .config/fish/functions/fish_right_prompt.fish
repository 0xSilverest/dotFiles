function fish_right_prompt
    set -l exit_code $status
    set -l duration $CMD_DURATION

    if test $exit_code -ne 0
        set_color red
    else
        set_color green
    end
    printf '%d' $exit_code

    if test $duration -ge 5000
        set_color brcyan
    else
        set_color blue
    end

    set -l millis (math $duration % 1000)
    set -l seconds (math -s0 $duration / 1000 % 60)
    set -l minutes (math -s0 $duration / 60000 % 60)
    set -l hours (math -s0 $duration / 3600000)
    if test $duration -lt 60000
        printf ' (%d.%03ds)' $seconds $millis
    else if test $duration -lt 3600000
        printf ' (%02d:%02d.%03d)' $minutes $seconds $millis
    else
        printf ' (%02d:%02d:%02d.%03d)' $hours $minutes $seconds $millis
    end

    set_color 666666
    printf ' < %s ' (date +%H:%M:%S)
    set_color normal
end
