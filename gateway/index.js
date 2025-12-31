const http = require('http');
const crypto = require('crypto');

const PORT = process.env.PORT || 8080; // 内部端口，外网映射在 compose 里改
const ENCRYPT_KEY = process.env.FEISHU_ENCRYPT_KEY;
const GITHUB_REPO = process.env.GITHUB_REPO;
const GITHUB_TOKEN = process.env.GITHUB_TOKEN;

// 解密函数
function decryptFeishuData(encryptStr, encryptKey) {
    const key = crypto.createHash('sha256').update(encryptKey).digest();
    const buff = Buffer.from(encryptStr, 'base64');
    const iv = buff.subarray(0, 16);
    const encryptedData = buff.subarray(16);
    const decipher = crypto.createDecipheriv('aes-256-cbc', key, iv);
    let decrypted = decipher.update(encryptedData);
    decrypted = Buffer.concat([decrypted, decipher.final()]);
    return JSON.parse(decrypted.toString());
}

const server = http.createServer(async (req, res) => {
    if (req.method === 'POST') {
        let body = '';
        req.on('data', chunk => { body += chunk.toString(); });
        req.on('end', async () => {
            try {
                let eventData = JSON.parse(body);

                // 1. 解密 & 握手
                if (eventData.encrypt) {
                    eventData = decryptFeishuData(eventData.encrypt, ENCRYPT_KEY);
                }
                if (eventData.challenge) {
                    res.writeHead(200, { 'Content-Type': 'application/json' });
                    return res.end(JSON.stringify({ challenge: eventData.challenge }));
                }

                // 2. 转发 GitHub
                if (eventData.header && eventData.header.event_type === 'im.message.receive_v1') {
                    const content = JSON.parse(eventData.event.message.content);
                    const text = content.text;
                    const open_id = eventData.event.sender.sender_id.open_id;

                    console.log('🚀 Forwarding to GitHub:', text);

                    await fetch(`https://api.github.com/repos/${GITHUB_REPO}/dispatches`, {
                        method: 'POST',
                        headers: {
                            'Authorization': `token ${GITHUB_TOKEN}`,
                            'Accept': 'application/vnd.github.v3+json',
                            'User-Agent': 'NodeJS-Forwarder'
                        },
                        body: JSON.stringify({
                            event_type: 'feishu_trigger',
                            client_payload: { user_command: text, user_id: open_id }
                        })
                    });
                }
                
                res.writeHead(200);
                res.end(JSON.stringify({ msg: 'ok' }));
            } catch (err) {
                console.error('Error:', err);
                res.writeHead(500);
                res.end('Internal Error');
            }
        });
    } else {
        res.writeHead(404);
        res.end();
    }
});

server.listen(PORT, () => console.log(`Server running on port ${PORT}`));