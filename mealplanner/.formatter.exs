[
  import_deps: [:phoenix],
  plugins: [:phoenix_live_view],
  inputs: ["*.{heex,ex}", "priv/*/seeds.exs", "{config,lib,test}/**/*.{heex,ex}"],
  subdirectories: ["priv/*/migrations"]
]
