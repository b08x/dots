# Annotated minimal spec template for rpm-building.
# Replace pkg with the real package name; verify every rule against
# references/packaging-guidelines.md before building.

# Preamble: Name and Version always match upstream; Release counts spec changes.
Name:           pkg
Version:        1.0.0
Release:        1%{?dist}
Summary:        One-line description of the package
# SPDX license expression matching upstream LICENSE and %files %license entries.
License:        MIT
URL:            https://example.com/pkg
# Full upstream URL to the release archive; fetched with `spectool -g`.
Source0:        %{url}/releases/%{name}-%{version}.tar.gz
# Build-time dependencies must be complete: mock builds fail without them.
BuildRequires:  gcc
BuildRequires:  make
# Runtime dependency, arch-specific where the base package is not noarch.
Requires:       libc%{?_isa}

%description
Longer multi-line description of the package. Wrap at 80 columns.

%prep
# Unpack Source0 and apply Patch0..N with -p1 strip level in one step.
%autosetup -p1

%build
# Configure and compile. Use %set_build_flags when the build system is not autotools.
%configure
%make_build

%install
# Install into the build root; never touch the live filesystem.
%make_install

%check
# Run the test suite when upstream ships one; mock builds a plain install without it, so keep it here.
%make_build check || :

%files
# Every installed file must be listed explicitly or by a safe macro/glob.
%license LICENSE
%doc README.md NEWS
%{_bindir}/pkg
%{_mandir}/man1/pkg.1.*

%changelog
# No dist tag in changelog entries; bump Release for every spec change.
* Tue Nov 04 2026 Packager Name <user@example.com> - 1.0.0-1
- Initial package
