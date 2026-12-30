# Choosing Ruby during bootstrap

Run `./bootstrap --only ruby` from a terminal, or select Ruby in the bootstrap menu.
The summary shows the distribution Ruby, installed rbenv versions and the current
rbenv global. A project's `.ruby-version` can still override that global.

- **Keep current configuration** checks default gems for the current global.
- **Install additional Ruby versions** keeps the global unchanged.
- **Change global Ruby** selects the distribution Ruby (`system`) or an installed version.
- **Configure both** installs first and then lets you choose the global.

The stable menu lists numeric MRI releases from `rbenv install --list`.
Browse all versions to search older releases and other implementations with Gum.
Without Gum, enter numbers separated by commas. Installed versions are marked.
Leaving a version unchecked never removes it.

After a batch finishes, retry failed versions or skip them. Only installed
versions and an available system Ruby are eligible for the global selection.
The step checks `files/default-gems.txt` only for the resulting global.

## Automatic runs

With `--all` or without a terminal, bootstrap selects system Ruby if it is at
least 4.0.0. Otherwise it installs and selects the configured rbenv version
(`SYNCOPATED_RUBY_VERSION`, default 4.0.4). Explicit global or batch settings
also bypass the Ruby menu. For example, to install two versions and keep the
distribution Ruby as the default, run

```bash
SYNCOPATED_RUBY_VERSIONS=3.4.8,4.0.4 SYNCOPATED_RUBY_GLOBAL=system ./bootstrap --only ruby
```

Set `SYNCOPATED_RUBY_GLOBAL` to a version to install and activate it, or to
`rbenv` to use the configured version. Automatic runs attempt the entire batch
and report failure if any build fails.
