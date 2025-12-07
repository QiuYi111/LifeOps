import cloud from '@lafjs/cloud'
import axios from 'axios'
import crypto from 'crypto'

export default async function (ctx: FunctionContext) {
  const { body } = ctx;

  // 0. 准备解密密钥 (从环境变量获取)
  const ENCRYPT_KEY = process.env.FEISHU_ENCRYPT_KEY;

  let eventData = body;

  // 1. 如果检测到加密字段，先解密
  if (body.encrypt) {
    if (!ENCRYPT_KEY) {
      console.error("❌ 错误: 收到加密消息但未配置 FEISHU_ENCRYPT_KEY");
      return { msg: "Configuration Error" };
    }

    try {
      eventData = decryptFeishuData(body.encrypt, ENCRYPT_KEY);
      console.log("🔓 解密成功:", eventData); // 调试用，稳定后可注释
    } catch (err) {
      console.error("❌ 解密失败:", err);
      return { msg: "Decryption Failed" };
    }
  } else {
    console.log("📦 收到明文消息:", body);
  }

  // 2. 处理飞书握手 (Challenge)
  // 解密后的数据里如果有 challenge，直接返回
  if (eventData.challenge) {
    return { challenge: eventData.challenge };
  }

  // 3. 接收消息并转发 GitHub
  // 注意：这里我们使用解密后的 eventData 来判断
  if (eventData.header && eventData.header.event_type === 'im.message.receive_v1') {
    try {
      const content = JSON.parse(eventData.event.message.content);
      const text = content.text;
      const open_id = eventData.event.sender.sender_id.open_id;


      console.log('🚀 User Command:', text);
      console.log('👤 Sender ID:', open_id); // 加个日志确认一下拿到 ID 了

      const GITHUB_REPO = process.env.GITHUB_REPO;
      const GITHUB_TOKEN = process.env.GITHUB_TOKEN;

      // 异步触发，不等待 GitHub 返回，防止飞书超时
      axios.post(
        `https://api.github.com/repos/${GITHUB_REPO}/dispatches`,
        {
          event_type: 'feishu_trigger',
          client_payload: { user_command: text,user_id: open_id }
        },
        {
          headers: {
            'Authorization': `token ${GITHUB_TOKEN}`,
            'Accept': 'application/vnd.github.v3+json'
          }
        }
      ).catch(e => console.error("GitHub Dispatch Error:", e));

    } catch (err) {
      console.error('Logic Error:', err);
    }
  }

  return { msg: 'ok' }
}

// --- 飞书解密算法辅助函数 ---
function decryptFeishuData(encryptStr, encryptKey) {
  // 1. 生成 Key: 对 Encrypt Key 进行 SHA256 哈希
  const key = crypto.createHash('sha256').update(encryptKey).digest();

  // 2. Base64 解码密文
  const buff = Buffer.from(encryptStr, 'base64');

  // 3. 提取 IV (前16字节) 和 密文 (剩余部分)
  const iv = buff.subarray(0, 16);
  const encryptedData = buff.subarray(16);

  // 4. AES-256-CBC 解密
  const decipher = crypto.createDecipheriv('aes-256-cbc', key, iv);
  let decrypted = decipher.update(encryptedData);
  decrypted = Buffer.concat([decrypted, decipher.final()]);

  // 5. 转回 JSON 对象
  return JSON.parse(decrypted.toString());
}
