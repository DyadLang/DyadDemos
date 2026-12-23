This is a set of demos for the Dyad modeling framework.

Each demo must:
- Be a standalone project that can run independently
- Have an `assets/icon.svg` file that is a clip-art representation of what that
  demo is meant for
- Have an entry in the toplevel README.md file that links to the demo's repository and
  provides a short description

Within each demo:
- Every component the user can see needs an icon and graphical metadata. Two
  kinds never appear as
  icons and are exempt:
  - test components
  - toplevel components
- Each library should have tests, they can be Julia-level tests or snapshot
  tests via the Dyad metadata (or both!).
Each demo lives in its own repository under DyadLang and appears here as a
git submodule under a vertical folder (for example
`capabilities/MultibodyDemo`):
- Change a demo in its own repository, not through the submodule. A
  submodule is checked out at a pinned commit with a detached HEAD, so
  commits made there are easily lost.
- In this repository, only update the pinned commit (`git submodule update
  --remote <path>`, then commit the new pointer) and the README entry, which
  links to the demo's repository and uses an absolute icon URL.
- A new demo gets its own DyadLang repository first, then a submodule and a
  README row in the section for its vertical.
