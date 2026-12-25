## CodeGraph

Use CodeGraph before grep or reading files to find or understand code. Its index is in `.codegraph/`.

- Ask with the `codegraph_explore` tool, or in a shell with `codegraph explore "<symbol names or question>"`. The answer has the source and the calls between the symbols.
- The index stays on each machine. In a new checkout or worktree, build it once with `codegraph init`.
- If answers look out of date, run `codegraph sync`.
