set last_status $status
echo

set_color -o yellow
echo -n (prompt_pwd)

set -l repo (git compact-status --branch)
if set -q repo[1]
  set_color -o brmagenta
  echo -n '  '
  echo -n $repo[1]
  echo -n ' '
  set_color -o red
  echo -n $repo[2]
end

set_color -o green
if test $last_status -ne 0
  set_color -o red
end

switch $fish_bind_mode
  case default
    echo -n ' ❮ '
  case visual
    echo -n ' V '
  case '*'
    echo -n ' λ '
end

set_color normal
