# OpenProblem

Open problems for Lean 4 libraries: a command that states one, and an executable that lists them.

An open problem is stated, never assumed. It is not an `axiom`, since a statement of unknown truth
may be false, or contradict a known theorem once combined with another open problem; a result
depending on one takes it as a hypothesis.

## Use

```toml
# lakefile.toml
[[require]]
name = "OpenProblem"
git = "https://github.com/FormalizedFormalLogic/open-problem"
rev = "v4.37.0"
```

```lean
import OpenProblem

/--
Is every even number from `4` on a sum of two primes?

- [HL23, §1, Conjecture A]
-/
open_problem goldbach := ∀ n, 4 ≤ n → Even n → ∃ p q, p.Prime ∧ q.Prime ∧ n = p + q

theorem conditional (h : goldbach) : … := …
```

`open_problem Name binders := p` is `def Name binders : Prop := p`, recorded as an open problem.
The docstring is mandatory.

```bash
lake build                                                # the list reads the oleans
lake exe open_problems MyLib --repository me/my-lib       # several roots are allowed
```

An open problem is listed when the module declaring it is a root or one of its submodules, so those
of a dependency are left out.

```
-r, --repository <OWNER/NAME>  the GitHub repository the source links point to (required)
-o, --output <FILE>            write the list here (default: open-problems.json)
    --revision <COMMIT>        the commit the source links point to
                               (default: $GITHUB_SHA, then the commit checked out)
    --allow-empty              write an empty list instead of failing when there is none
```

It exits `0` when the list is written, `1` when it cannot be, and `2` on bad usage. Run it from the
root of the package, which has to be the root of the repository for the source links to resolve.

## The list

```json
{
  "repository": "me/my-lib",
  "revision": "<commit>",
  "updated": "2026-12-19",
  "problems": [
    {
      "name": "goldbach",
      "module": "MyLib.Goldbach",
      "path": "MyLib/Goldbach.lean",
      "line": 5,
      "url": "https://github.com/me/my-lib/blob/<commit>/MyLib/Goldbach.lean#L5",
      "description": "Is every even number from `4` on a sum of two primes?",
      "citations": [{ "key": "HL23", "locator": "§1, Conjecture A" }],
      "source": "open_problem goldbach := …"
    }
  ]
}
```

`citations` holds the last lines of the docstring of the form `- [key]` or `- [key, locator]`, and
`description` the rest of it.

## Versions

The package reads Lean's own internals, so it builds only under the Lean it was written for. `main`
follows the newest release, release candidates included: `update-deps.yml` opens the bump, and
merging it tags that commit with the Lean version it builds under. Require the tag your toolchain
is on.

Between two releases there is no tag. To take something that landed since, require its commit.

## Developing

```bash
just test
```

## LICENSE

[Apache License 2.0](LICENSE)
