#!/bin/sh
nixgit() { sudo git -c safe.directory=/etc/nixos -C /etc/nixos "$@"; }

# If configuration.nix already has uncommitted edits, offer to skip vim
editConfig=y
if ! nixgit diff --quiet HEAD -- configuration.nix 2>/dev/null; then
  echo "configuration.nix already has uncommitted changes:"
  nixgit --no-pager diff HEAD -- configuration.nix
  echo "Skip opening vim and build these changes? (y)"
  read response
  [ "$response" = "y" ] && editConfig=n
fi

if [ "$editConfig" = "y" ]; then
  echo "Launching configuration.nix in vim"
  sleep 0.7
  sudo vim /etc/nixos/configuration.nix
fi
echo "Running nixos-rebuild switch"
sleep 0.7
echo "Upgrade? (y)"
read response
if [ "$response" = "y" ]; then
  sudo nixos-rebuild switch --upgrade
else
  sudo nixos-rebuild switch
fi
