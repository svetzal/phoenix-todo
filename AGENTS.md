# Todo agent guidance

A starter to-do list in Phoenix LiveView. Keep it small: one page, one context
(`Todo.Items`), no accounts. See [README.md](README.md) to set it up and run it.

## Interface

Armature supplies the components and the design tokens. Before you change
anything visible, read `deps/armature/usage-rules.md` and
`deps/armature/usage-rules/skills/armature-design/SKILL.md`. Where they differ
from Phoenix's usual generated components, Armature's rules win.

- Literal colours and sizes belong in `assets/css/tokens.css` only. The dark
  palette is there twice, for the system preference and for an explicit choice.
  Keep the two the same.
- Register a hook in `assets/js/app.js` only when a component on the page needs
  it. Today those are the dialog and the toasts.
- The theme switch is in the root layout, outside the LiveView, because
  `armature-theme.js` ignores switches inside one.
- Look at the page in light, in dark and at phone width, and use it from the
  keyboard. Tests do not show lost focus.

## Code

- Queries live in `Todo.Items`, not in the LiveView.
- Another tab may have deleted an item. Functions that take an id return
  `{:error, :not_found}`, and the page says so and reloads the list.
- Tests use the Ecto sandbox and no other I/O, clock or sleep. The contrast
  check reads stylesheets, so it is the `mix tokens.check` gate, not a test.

## Before you push

Run every gate in `.hone-gates.json`.
