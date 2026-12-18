import Cli
import OpenProblem.Collect

/-!
# The command line
-/

open Lean Cli

namespace OpenProblem.Cli

/-- The output of `git` with the arguments `args`, without its final newline. -/
def git (args : Array String) : IO String := do
  let out ← IO.Process.output { cmd := "git", args }
  if out.exitCode != 0 then
    throw <| IO.userError s!"`git {" ".intercalate args.toList}` failed: {out.stderr.trimAscii}"
  return out.stdout.trimAscii.toString

private def moduleName (m : ModuleName) : Name := m

private def runOpenProblems (p : Parsed) : IO UInt32 := do
  let roots := (p.variableArgsAs! ModuleName).map moduleName
  if roots.isEmpty then
    IO.eprintln "open_problems: expected at least one root module"
    return 2
  let some repository := (p.flag? "repository").map (·.as! String)
    | IO.eprintln "open_problems: expected `--repository <OWNER/NAME>`"
      return 2
  let output : System.FilePath := p.flag! "output" |>.as! String
  try
    let revision ← match p.flag? "revision", ← IO.getEnv "GITHUB_SHA" with
      | some r, _ => git #["rev-parse", "--verify", r.as! String]
      | none, some r => git #["rev-parse", "--verify", r]
      | none, none => git #["rev-parse", "--verify", "HEAD"]
    let updated ← git #["show", "--no-patch", "--format=%cs", revision]
    initSearchPath (← findSysroot)
    unsafe enableInitializersExecution
    let env ← importModules (loadExts := true) (roots.map ({ module := · })) {}
    let (problems, _) ← (collect roots repository revision).toIO
      { fileName := "<open_problems>", fileMap := default } { env }
    if problems.isEmpty && !p.hasFlag "allow-empty" then
      throw <| IO.userError "no open problem found; pass `--allow-empty` if there is none yet"
    if let some dir := output.parent then IO.FS.createDirAll dir
    IO.FS.writeFile output (toJson { repository, revision, updated, problems : Output }).pretty
    IO.println s!"open_problems: wrote {problems.size} open problem(s) to {output}"
    return 0
  catch e =>
    IO.eprintln s!"open_problems: {e}"
    return 1

def openProblemsCmd : Cmd := `[Cli|
  open_problems VIA runOpenProblems; ["0.1.0"]
  "Write the open problems declared by `open_problem` under <ROOT>... to a JSON file. It reads \
   the oleans and the sources, so run it through lake from the root of the package after a build: \
   `lake exe open_problems MyLib --repository me/my-lib`. Exits 0 when the list is written, 1 when \
   it cannot be, and 2 on bad usage."

  FLAGS:
    r, repository : String; "The GitHub repository the source links point to, as `owner/name`."
    o, output : String;     "Write the list here."
    revision : String;      "The commit the source links point to; defaults to `$GITHUB_SHA`, then \
                             to the commit checked out."
    "allow-empty";          "Write an empty list instead of failing when there is no open problem."

  ARGS:
    ...roots : ModuleName;  "A root module; its submodules are read too."

  EXTENSIONS:
    defaultValues! #[("output", "open-problems.json")]
]

/-- The entry point; unlike `Cmd.validate`, bad usage exits 2. -/
def main (args : List String) : IO UInt32 := do
  match openProblemsCmd.process args with
  | .ok (cmd, p) =>
    if p.hasFlag "help" then
      p.printHelp
      return 0
    if p.hasFlag "version" then
      p.printVersion!
      return 0
    cmd.run p
  | .error (cmd, err) =>
    cmd.printError err
    return 2

end OpenProblem.Cli
