def "parse vars" [] {
  $in | from csv --noheaders --no-infer | rename 'op' 'name' 'value'
}

def --env "update-env" [] {
  for $var in $in {
    if $var.op == "set" {
      if ($var.name =~ '(?i)^path$') {
        $env.PATH = ($var.value | split row (char esep))
      } else {
        load-env {($var.name): $var.value}
      }
    } else if $var.op == "hide" {
      try { hide-env $var.name }
    }
  }
}
export-env {
  $env.__MISE_ORIG_PATH = r#'/home/quocanh/.local/share/google-cloud-sdk/bin:/home/quocanh/.local/share/flutter/bin:/home/quocanh/.local/share/android-studio/bin:/home/quocanh/.local/state/nix/profile/bin:/home/quocanh/.local/bin:/home/quocanh/.local/share/dotfiles/bin:/home/quocanh/.local/share/cargo/bin:/home/quocanh/.local/share/pnpm:/home/quocanh/.local/share/go/bin:/nix/var/nix/profiles/default/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin'#
$env.PATH = (r#'/home/quocanh/.local/share/mise/shims:/home/quocanh/.local/share/google-cloud-sdk/bin:/home/quocanh/.local/share/flutter/bin:/home/quocanh/.local/share/android-studio/bin:/home/quocanh/.local/state/nix/profile/bin:/home/quocanh/.local/bin:/home/quocanh/.local/share/dotfiles/bin:/home/quocanh/.local/share/cargo/bin:/home/quocanh/.local/share/pnpm:/home/quocanh/.local/share/go/bin:/nix/var/nix/profiles/default/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin'# | split row (char esep))

  '' | parse vars | update-env
  $env.MISE_SHELL = "nu"
  let mise_hook = {
    condition: { "MISE_SHELL" in $env }
    code: { mise_hook }
  }
  add-hook hooks.pre_prompt $mise_hook
  add-hook hooks.env_change.PWD $mise_hook
}

def --env add-hook [field: cell-path new_hook: any] {
  let field = $field | split cell-path | update optional true | into cell-path
  let old_config = $env.config? | default {}
  let old_hooks = $old_config | get $field | default []
  $env.config = ($old_config | upsert $field ($old_hooks ++ [$new_hook]))
}

# `main` is a Nushell command, so the external completer that `mise completion nu`
# installs never sees `mise <Tab>`. Ask mise for the candidates instead.
def "nu-complete mise" [context: string] {
  let out = (try { ^"/home/quocanh/.local/state/nix/profile/bin/mise" __complete_word__ --shell nu --line $context | complete } catch { null })
  if $out == null or $out.exit_code != 0 { return null }
  let marker = "\u{1}"
  let lines = ($out.stdout | lines | where {|l| $l != "" })
  let wants_paths = ($lines | any {|l| $l | str starts-with $marker })
  let candidates = (
    $lines
    | where {|l| not ($l | str starts-with $marker) }
    | each {|l|
      let parts = ($l | split row (char tab))
      {
        value: ($parts | get 0)
        description: (if ($parts | length) > 1 { $parts | get 1 } else { "" })
      }
    }
  )
  if ($candidates | is-empty) and $wants_paths { null } else { $candidates }
}

export def --env --wrapped main [command?: string@"nu-complete mise", --help, ...rest: string@"nu-complete mise"] {
  let commands = ["deactivate", "shell", "sh"]

  if ($command == null) {
    ^"/home/quocanh/.local/state/nix/profile/bin/mise"
  } else if ($command == "activate") {
    $env.MISE_SHELL = "nu"
  } else if ($command in $commands) {
    ^"/home/quocanh/.local/state/nix/profile/bin/mise" $command ...$rest
    | parse vars
    | update-env
  } else {
    ^"/home/quocanh/.local/state/nix/profile/bin/mise" $command ...$rest
  }
}

def --env mise_hook [] {
  ^"/home/quocanh/.local/state/nix/profile/bin/mise" hook-env -s nu
    | parse vars
    | update-env
}

