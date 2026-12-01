# Fix-ups for bash-it's stock `lambda` theme. Managed by dev-setup
# (roles/bash/files/lambda-prompt.bash), installed to ~/.bash_it/custom/.
#
# The stock theme sets PROMPT_COMMAND='start_time=...; set_prompt', so the
# timer starts when the prompt is drawn and "took Nms" only ever measures
# prompt rendering. It also replaces any existing PROMPT_COMMAND.
# Here the timer starts via a preexec hook (just before a command runs) and
# the prompt is drawn via a precmd hook, so "took" reports real command time
# and is hidden after an empty Enter.

if [[ "${BASH_IT_THEME:-}" == "lambda" ]] && declare -F set_prompt > /dev/null; then
	PROMPT_COMMAND="${PROMPT_COMMAND//'start_time=$(date +%s%3N); set_prompt'/}"

	_lambda_preexec() {
		start_time=$(date +%s%3N)
	}

	_lambda_precmd() {
		: "${start_time:=$(date +%s%3N)}"
		set_prompt
		unset start_time
	}

	safe_append_preexec _lambda_preexec
	safe_append_prompt_command _lambda_precmd
fi
