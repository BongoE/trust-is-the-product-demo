# Recording script: 12 minutes, one take is fine

Screen + camera. Terminal font large. Browser tab with Prometheus (`localhost:9090`) ready.
Run `./scripts/up.sh` BEFORE recording; it takes a few minutes.

| Time | On screen | Say (roughly) |
|---|---|---|
| 0:00 | Camera | Who you are in two lines. "In the next twelve minutes an AI agent is going to diagnose a broken Kubernetes workload, propose a fix, and get it half right. The interesting part is the half." |
| 0:45 | `kubectl -n demo get pods`, `curl localhost:9898` | A healthy podinfo on a kind cluster, Prometheus scraping it. Nothing special. |
| 1:30 | `./scripts/break.sh` | "I'm going to break it the way real incidents break: not one clean fault." Don't say what the faults are. |
| 2:30 | `kubectl -n demo get pods` showing CrashLoopBackOff | Read the symptom aloud. Open the skill file. |
| 3:00 | `skills/k8s-diagnose/SKILL.md` | Point at three lines: allowed commands, "forbidden even if asked", step 4 "before you assert what a controller did, quote the line". "This file is the product. The agent is interchangeable." |
| 4:00 | Agent session | Paste the prompt. Let it run. Narrate what it is reading, not what you think. |
| 6:30 | The proposal `.md` | Read the evidence section aloud. Find the OOMKilled line. "That's observed. Good." |
| 7:15 | Pause | "Now the one check I do before I say yes." Run `./scripts/verify.sh`. OOMKilled count confirms the claim. |
| 7:45 | `kubectl apply -f proposals/<file>.yaml` | Human applies. Say that out loud: the human applies. |
| 8:15 | `./scripts/verify.sh` again | If the agent raised only the memory limit: restarts stop, OOMKilled stops growing, but Ready pods = 0 and endpoints empty. "The agent was right about what it found and wrong about being done." If the agent caught both faults: say so, and show step 5 of the skill that made it look. Either outcome is a good video. |
| 9:30 | Tell the agent "applied, verify" | It must report pass/fail per check. If it claims success on a partial result, that is your best 20 seconds; keep it. |
| 10:30 | Camera | Three lines: agents are cheap to build and expensive to trust; the gate is the product; the gate here is 60 lines of markdown and four PromQL queries. |
| 11:30 | End card | Name, "Trust Is the Product", repo URL, where you are speaking next. |

Checklist after recording: trim dead air, no speed-up, captions on, title it exactly like the talk,
public, link in every CFP's "previous talk" field.
