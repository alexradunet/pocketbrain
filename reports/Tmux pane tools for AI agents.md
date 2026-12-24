# Keep `pane`, but fix four defects

*Update, 24 December 2026: the four defects below are fixed. `pane paste` now takes one line only, in every pane, which is
stricter than the fixes recommended here. It also rejects malformed pane IDs and panes with their input turned off.*

**Keep `pane`. You are partly reinventing a wheel, but none of the existing ones we found fits this machine better.** The nearest match is `tmux-bridge` from smux, a bash script with 1,526 GitHub stars. It also lists panes, reads them and types without Enter, for any harness that can run a shell command ([smux](https://github.com/ShawnPana/smux)). It does not find the pane beside you, and it does not refuse multi-line text that a shell would run line by line. Among the tools whose source was read, only `pane` does both. None of the tools reviewed is packaged in Alpine edge. However, `pane` is not yet as safe as it claims: tests on private tmux servers confirmed four defects, and in two of them a pasted line ran without Enter. Fix those before relying on "not run". The fixes are a few extra checks in the script and need no new dependency.

*Evidence: "tested" means run on private tmux 3.8a servers on 23 December 2026. Third-party tools were only read in source or documentation, never run. Conclusions drawn from that reading are marked "inferred".*

## The closest tools each miss something `pane` has

| Option | Any harness? | Needs | Last commit | Enter | Multi-line and control characters | Finds the neighbour? |
|---|---|---|---|---|---|---|
| **`pane`** | Yes, through the shell | sh, tmux | Yours to maintain | Never sent | Refuses several lines if the pane reports no bracketed paste; strips ASCII controls | **Yes**, also from barec's sidebar |
| [smux `tmux-bridge`](https://github.com/ShawnPana/smux/blob/HEAD/scripts/tmux-bridge) | Yes, through the shell | bash, tmux; its `ps -p` call fails on BusyBox | Oct 2026 | Separate command | No checks | No; ID, address or label |
| [bnomei/tmux-mcp](https://github.com/bnomei/tmux-mcp) | MCP only | One Rust binary, musl build | Jul 2026 | Never in its paste tool | Bracketed paste, but no check that the pane supports it | No |
| [libtmux-mcp](https://github.com/tmux-python/libtmux-mcp) | MCP only | Python 3.11+ | Dec 2026, alpha | Never in its paste tool | Same gap | No; marks your own pane |
| [nickgnd/tmux-mcp](https://github.com/nickgnd/tmux-mcp) | MCP only | Node | Aug 2025 | **On by default** | No bracketed paste | No |
| [`tmux-cli`](https://github.com/pchalasani/claude-code-tools) | Yes, through the shell | Python 3.11+ and a large suite | Dec 2026 | **On by default** | Plain key sending | No |
| [`tmcmt send`](https://github.com/shadowfax92/tmcmt) | Yes, through the shell | Go to build | May 2026 | Only with `--enter` | Source not reviewed | No; the README shows a pane ID |

**Bracketed paste** means the program marks pasted text as one block, so line breaks do not act as Enter. BusyBox `ash`, your login shell, does not support it ([BusyBox source](https://busybox.net/downloads/busybox-1.38.0.tar.bz2)). This matters more than whether a tool "sends Enter". **Tested:** two lines sent with `send-keys -l`, the method smux uses, ran the first line at once in both BusyBox sh and bash.

The MCP servers have a second limit: they serve only harnesses that speak MCP. barec has just a bash tool, so a shell command suits it and Claude Code alike. If you ever need MCP, bnomei/tmux-mcp looks like the best fit, though nobody has started its binary on this host.

## Harnesses, plugins and skills do not fill the gap

**Harnesses.** Reading the user's terminal is built in mainly where the vendor controls the terminal, such as [Claude Code's VS Code extension](https://code.claude.com/docs/en/vs-code-guide.md) or [Warp](https://docs.warp.dev/agents/capabilities/full-terminal-use.md). The official pages checked for Claude Code, Codex, Gemini CLI, OpenCode and Aider describe no way to read a neighbouring tmux pane. Not every page was checked.

**Plugins.** Established ones such as [tmux-thumbs](https://github.com/fcsonline/tmux-thumbs) are keyboard pickers for a person. [TmuxAI](https://github.com/alvinunreal/tmuxai) is a complete assistant, not a helper for another one.

**Skills.** Most published tmux skills teach the agent to send keys and press Enter, often in separate sessions ([example](https://raw.githubusercontent.com/mitsuhiko/agent-stuff/main/skills/tmux/SKILL.md)). A skill with raw tmux commands could replace `pane read`, but it would leave the paste checks to the model.

**tmux itself.** It supplies the parts, and since 3.7 it makes most pasted control characters harmless ([changes](https://raw.githubusercontent.com/tmux/tmux/3.8a/CHANGES)). It still lets a carriage return through (**tested**), and it never refuses multi-line text ([source](https://raw.githubusercontent.com/tmux/tmux/3.8a/cmd-paste-buffer.c)). Its `{last}` target can point at the agent's own pane (inferred). So the script is thin glue, but the glue does useful work.

## Four confirmed defects need fixing first

All four were reproduced; the raw results are in `~/Vault/research/Tmux pane tools for AI agents/live_tests.md`. The fixes are recommendations and have not been written or tested.

| Defect | What happened | Recommended fix |
|---|---|---|
| **1. tmux inside tmux** | The outer tmux reported bracketed paste, but the inner shell had none. The first of two lines ran. | Refuse multi-line text when the target runs `tmux` or is a barec sidebar. Do the same for `ssh`, because `pane` cannot see what runs remotely. |
| **2. Outdated flag** | The flag was still on over a plain `sh`. The middle of three lines ran. The test set the flag artificially; a crash or dropped connection could leave it the same way (inferred). | Treat `sh` and `ash` as having no bracketed paste, whatever the flag says. |
| **3. Wrong target accepted** | A target that is not a `%ID` was ignored, and the text went to the neighbour. | In `paste`, stop with an error on any leftover argument. |
| **4. False success** | Input to the pane was disabled. `pane` reported success, but nothing arrived. | Check `pane_input_off` first and fail. |

Fix 3 is the simplest, and 1 and 2 matter most. Fixes 1 and 2 rely on the program name tmux reports, so they cover the known cases rather than every wrapper. The cost is that you lose multi-line paste into ssh panes; a file is the safer route there.

Three smaller gaps come from reading the source and were not reproduced. The flag check and the paste are separate calls, so the pane can change in between; one `if-shell -F` call narrows that gap. `pane read %1 ""` returns the whole history. The filter also keeps invisible Unicode characters, which could mislead you when you review a line, although no way to run a command with them was found.

Two limits remain after any fix. "Without Enter" is only safe at a shell prompt: in `less` or `vi`, a single pasted letter can act at once (inferred). And `pane` prevents accidents, not misuse, because an agent with a shell can call tmux directly. tmux's access control [separates users, not programs of one user](https://raw.githubusercontent.com/tmux/tmux/3.8a/tmux.1).

## Borrow one idea later, and skip the rest

**Pane labels** are the best candidate. smux stores a name in a tmux option, so an agent can target `build` instead of `%7`. Add this only if you regularly use more than two panes.

smux also refuses to type into a pane that has not been read since the last action ([skill](https://raw.githubusercontent.com/ShawnPana/smux/main/skills/smux/SKILL.md)). That adds little while a person presses Enter, but it would be worth having if `pane` ever gains a command that sends keys. Leave out waiting for results, key sending and agent-to-agent messages: they serve agents that run commands themselves, which is the opposite of your design.

## Conclusion

The case for keeping `pane` rests on its paste checks and neighbour lookup, not on listing or reading, which many tools do. That makes the four fixes part of the decision: without the first two, its main advantage over smux has holes in the cases most likely to surprise you.

Reconsider if you want agents to run commands and wait for results, or if `pane` starts to grow in that direction. At that point an existing tool is the better choice. The search covered the main tools but not every small project, so a closer match could exist.
