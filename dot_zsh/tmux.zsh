# Make short hostname only if it is not an IP address
__tm_get_hostname(){
  local HOST="$(echo $* | rev | cut -d ' ' -f 1 | rev)"
  if echo $HOST | grep -e "^[0-9]\+\.[0-9]\+\.[0-9]\+\.[0-9]\+" -q; then
      echo $HOST
  else
      echo $HOST | cut -d . -f 1
  fi
}

__tm_get_current_window(){
  command tmux list-windows | awk -F : '/\(active\)$/{print $1}'
}

# Rename window according to __tm_get_hostname and then restore it after the command
__tm_command() {
  if [ -n "$TMUX" ]; then
      __tm_window=$(__tm_get_current_window)
      # Use current window to change back the setting. If not it will be applied to the active window
      trap "command tmux set-window-option -t $__tm_window automatic-rename on 1>/dev/null" EXIT
      command tmux rename-window "$(__tm_get_hostname $*)"
  fi
  command "$@"
}

# A remote TUI that dies without cleaning up (dropped link, kill, crash)
# leaves mouse reporting on, so mouse movement types escape codes into the
# shell. Turn every mouse mode off whenever ssh returns.
__tm_mouse_off() {
  [ -t 1 ] && printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?1015l'
}

ssh() {
  __tm_command ssh "$@"
  local rc=$?
  __tm_mouse_off
  return $rc
}

# Handy tmux aliases
alias tma="tmux attach-session -t"
alias tmk="tmux kill-session -t"
alias tmls="tmux list-sessions"

# Make sure we use 256 colours
[ -n "$TMUX" ] && export TERM=screen-256color

# Prevent running tmux command directly if already in a tmux session
# This prevents the "sessions should be nested with care" error
tmux() {
  if [ -z "$TMUX" ]; then
    command tmux "$@"
  else
    echo "Already in a tmux session. Use 'command tmux' to force."
  fi
}
