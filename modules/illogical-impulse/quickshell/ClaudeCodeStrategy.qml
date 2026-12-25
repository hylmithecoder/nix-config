import QtQuick
import qs.modules.common.functions as CF

/**
 * Menjawab lewat Claude Code (`claude -p`), bukan curl. Hanya baca: tool yang
 * mengubah file atau menjalankan perintah tidak pernah diberikan ke modelnya.
 * Riwayat dikirim ulang tiap giliran, jadi /clear, /load, edit, dan regenerate
 * tetap sesuai dengan yang tampil di panel.
 */
ApiStrategy {
    readonly property string allowedTools: "Read,Grep,Glob,WebSearch,WebFetch"
    // Isi file yang dibaca ikut terkirim ke model, jadi rahasia ditutup.
    readonly property var deniedPaths: [
        "~/.ssh/**", "~/.gnupg/**", "~/.aws/**", "~/.kube/**", "~/.docker/**",
        "~/.claude/**", "~/.claude.json", "~/.config/gh/**", "~/.config/google-chrome/**",
        "~/.local/share/keyrings/**", "**/.env", "**/.env.*", "**/*.pem", "**/*.key", "**/*.keystore"
    ]
    property string modelName
    property string instructions
    property string prompt

    function quote(text) {
        return `'${CF.StringUtils.shellSingleQuoteEscape(text)}'`;
    }

    function buildEndpoint(model: AiModel): string {
        return model.endpoint;
    }

    function buildRequestData(model: AiModel, messages, systemPrompt: string, temperature: real, tools: list<var>, filePath: string) {
        const turns = messages.filter(m => m.rawContent.length > 0);
        const history = turns.slice(0, -1).map(m => `<${m.role}>\n${m.rawContent}\n</${m.role}>`).join("\n");
        let text = turns.length > 0 ? turns[turns.length - 1].rawContent : "";
        if (history.length > 0) text = `<conversation_history>\n${history}\n</conversation_history>\n\n${text}`;
        if (filePath && filePath.length > 0) text += `\n\nAttached file: ${filePath}`;

        modelName = model.model;
        prompt = text;
        instructions = systemPrompt + "\n\nYou are Claude Code running read-only inside a desktop sidebar. You can read files and search the web, but cannot edit files or run commands; when that is needed, give the user the command to run themselves.";
        return {};
    }

    function buildAuthorizationHeader(apiKeyEnvVarName: string): string {
        return "";
    }

    function finalizeScriptContent(scriptContent: string): string {
        const settings = JSON.stringify({ permissions: { deny: deniedPaths.map(p => `Read(${p})`) } });
        return "#!/usr/bin/env bash\n"
            + `export PATH="$HOME/.local/bin:$PATH"\n`
            + `cd "$HOME" || exit 1\n`
            + `printf '%s' ${quote(prompt)} | claude -p`
            + ` --model ${quote(modelName)}`
            + " --output-format stream-json --verbose --include-partial-messages"
            + ` --tools ${allowedTools} --allowedTools ${allowedTools} --permission-mode dontAsk`
            + " --setting-sources '' --strict-mcp-config --disable-slash-commands --no-session-persistence"
            + ` --settings ${quote(settings)}`
            + ` --system-prompt ${quote(instructions)}\n`;
    }

    function append(message, text) {
        message.rawContent += text;
        message.content += text;
    }

    function parseResponseLine(line, message) {
        const data = JSON.parse(line);

        if (data.type === "stream_event" && !data.parent_tool_use_id) {
            const event = data.event;
            if (event.type === "content_block_start" && event.content_block.type === "text" && message.rawContent.length > 0) {
                append(message, "\n\n");
            } else if (event.type === "content_block_delta" && event.delta.type === "text_delta") {
                append(message, event.delta.text);
            }
        }

        // Tetap tampil "berpikir" selama Claude masih membaca file atau mencari
        message.thinking = message.rawContent.length === 0 && data.type !== "result";

        if (data.type === "result") {
            if (data.is_error || message.rawContent.length === 0) {
                append(message, `**Error**: ${data.result || (data.errors ?? []).join("\n") || data.subtype}`);
            }
            const usage = data.usage ?? {};
            const input = (usage.input_tokens ?? 0) + (usage.cache_creation_input_tokens ?? 0) + (usage.cache_read_input_tokens ?? 0);
            const output = usage.output_tokens ?? 0;
            // Tanpa `finished`: prosesnya masih hidup sebentar setelah baris ini, dan
            // pesan yang dikirim sebelum ia keluar akan hilang. Ditandai selesai saat keluar.
            return { tokenUsage: { input: input, output: output, total: input + output } };
        }
        return {};
    }

    function onRequestFinished(message) {
        if (message.rawContent.length === 0) {
            message.thinking = false;
            append(message, "**Error**: Claude Code tidak menjawab. Jalankan `claude` di terminal untuk memeriksa login-nya.");
        }
        return {};
    }
}
