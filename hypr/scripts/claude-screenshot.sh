#!/usr/bin/env bash
# Full-screen screenshot -> Claude Code answers/analyses it -> notification.
# Usage: claude-screenshot.sh
# Override model with CLAUDE_SHOT_MODEL (default: claude-haiku-5-5).

MODEL="${CLAUDE_SHOT_MODEL:-claude-haiku-5-5}"
DIR="${XDG_RUNTIME_DIR:-/tmp}/claude-shot"
mkdir -p "$DIR"
IMG="$DIR/shot.jpg"
APP="Claude"
ICON="claude-desktop"
DESKTOP="string:desktop-entry:com.anthropic.Claude"
TAG="string:x-canonical-private-synchronous:claude-shot"

grim -t jpeg -q 80 "$IMG" || exit 1

PROMPT="Read the image at $IMG. It is a screenshot the user just took because they want you to deal with it.
- Question, quiz, problem, fill-in-the-blank, multiple choice, maths: ANSWER IT (e.g. 'B) 42', or the blank words in order). Several questions: answer each, e.g. '1) B  2) C  3) true'.
- Error/log: cause and fix. Foreign text: translate. Anything else: best guess at what the user wants, brief analysis.
Never ask questions, never refuse to guess.
OUTPUT FORMAT (shown in a tiny notification, anything longer gets cut off):
Line 1 = the answer itself, MAX 30 characters.
Line 2 = a very short reason, MAX 60 characters (count them!). Omit if not needed.
Nothing else. Plain text, no markdown, no labels like 'Answer:'."

ANSWER=$(claude -p "$PROMPT" \
  --model "$MODEL" \
  --effort low \
  --tools Read \
  --allowedTools Read \
  --strict-mcp-config \
  --setting-sources "" \
  --no-session-persistence \
  < /dev/null 2>"$DIR/err.log")
STATUS=$?

if [[ $STATUS -ne 0 || -z "$ANSWER" ]]; then
  notify-send -a "$APP" -i "$ICON" -h "$DESKTOP" -h "$TAG" -u critical "Claude failed" "$(head -c 200 "$DIR/err.log")"
  exit 1
fi

TITLE=$(printf '%s\n' "$ANSWER" | sed -n '1p')
BODY=$(printf '%s\n' "$ANSWER" | sed -n '2,$p' | tr '\n' ' ' | sed 's/ *$//')
# hard limits so nothing gets cut off by the notification popup
(( ${#TITLE} > 34 )) && TITLE="${TITLE:0:33}…"
(( ${#BODY} > 80 )) && BODY="${BODY:0:79}…"
printf '%s\n' "$ANSWER" > "$DIR/last-answer.txt"
notify-send -a "$APP" -i "$ICON" -h "$DESKTOP" -h "$TAG" "$TITLE" "$BODY"
printf '%s\n' "$ANSWER"   # also print when run from a terminal
