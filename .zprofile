# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/mateo/.docker/bin"
# End of Docker Desktop section.

eval "$(/opt/homebrew/bin/brew shellenv)"

path=(
  "$HOME/.local/bin"
  "$HOME/go/bin"
  "$HOME/.cargo/bin"
  "$HOME/.docker/bin"
  "$HOME/.stripe/bin"
  $path
)
