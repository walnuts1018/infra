#!/bin/sh
set -eu

workspace={{workspace.path}}
repository_url={{repository.clone_url}}
repository_branch={{repository.branch}}

{{git.identity_setup}}
git config --global --add safe.directory '*'
git config --global url."https://github.com/".insteadOf "git@github.com:"
git config --global url."https://github.com/".insteadOf "ssh://git@github.com/"
{{github.auth_setup}}

sh /etc/kandev-worker/prepare-workspace.sh "$workspace" "$repository_url" "$repository_branch"
cd "$workspace"
if [ -n "$repository_url" ]; then
  :
  {{repository.setup_script}}
fi

{{kandev.agents.install}}
