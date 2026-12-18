import Lean
import OpenProblem.Attribute

/-!
# The list of open problems

Collects the open problems declared under given root modules.
-/

open Lean

namespace OpenProblem

/-- An open problem as listed on the page. -/
structure Entry where
  /-- The full name of the declaration. -/
  name : String
  module : String
  /-- The source file, relative to the root of the package. -/
  path : String
  /-- The line the declaration, with its docstring, starts on. -/
  line : Nat
  url : String
  docstring : String
  /-- The declaration as written in the source, without its docstring. -/
  source : String
deriving ToJson

/-- The list written by the executable. -/
structure Output where
  repository : String
  /-- The commit the list is generated from. -/
  revision : String
  /-- The date of `revision`, as `YYYY-MM-DD`. -/
  updated : String
  problems : Array Entry
deriving ToJson

/-- The path of the source file of `module`, relative to the root of the package. -/
def modulePath (module : Name) : String :=
  "/".intercalate (module.components.map (·.toString)) ++ ".lean"

/-- The entry of the open problem `name`, declared in `module`. -/
def entry (repository revision : String) (module name : Name) : CoreM Entry := do
  let path := modulePath module
  let some ranges ← findDeclarationRanges? name
    | throwError "no declaration range is recorded for `{name}`"
  let doc := (← findDocString? (← getEnv) name).getD ""
  -- The declaration starts on the line of its name: the lines above it hold the docstring.
  let lines := (← IO.FS.readFile path).splitOn "\n" |>.toArray
  let source := "\n".intercalate
    (lines.extract (ranges.selectionRange.pos.line - 1) ranges.range.endPos.line).toList
  return {
    name := name.toString, module := module.toString, path
    line := ranges.range.pos.line
    url := s!"https://github.com/{repository}/blob/{revision}/{path}#L{ranges.range.pos.line}"
    docstring := doc.trimAscii.toString
    source := source.trimAsciiEnd.toString }

/-- The open problems declared in `roots` and their submodules, ordered by source file and line. -/
def collect (roots : Array Name) (repository revision : String) : CoreM (Array Entry) := do
  let env ← getEnv
  let mut entries := #[]
  for h : i in [:env.header.moduleNames.size] do
    let module := env.header.moduleNames[i]
    unless roots.any (·.isPrefixOf module) do continue
    for name in openProblemAttr.ext.getModuleEntries env i do
      entries := entries.push (← entry repository revision module name)
  return entries.qsort fun a b => a.path < b.path || (a.path == b.path && a.line < b.line)

end OpenProblem
