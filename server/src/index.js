import { WebSocketServer, WebSocket } from "ws";

const port = Number(process.env.PORT || 8080);
const wss = new WebSocketServer({ port });

wss.on("connection", (socket) => {
  socket.send(JSON.stringify({
    type: "system",
    text: "Подключено к Jamarikgramm",
    sentAt: new Date().toISOString()
  }));

  socket.on("message", (raw) => {
    let message;
    try {
      message = JSON.parse(raw.toString());
    } catch {
      socket.send(JSON.stringify({ type: "error", text: "Некорректный JSON" }));
      return;
    }

    if (message.type !== "chat" || typeof message.text !== "string") return;
    const text = message.text.trim().slice(0, 4000);
    if (!text) return;

    const outgoing = JSON.stringify({
      type: "chat",
      sender: String(message.sender || "Гость").slice(0, 40),
      text,
      sentAt: new Date().toISOString()
    });

    // Прототип: широковещательная рассылка всем подключённым клиентам.
    for (const client of wss.clients) {
      if (client.readyState === WebSocket.OPEN) client.send(outgoing);
    }
  });
});

console.log(`Jamarikgramm WebSocket server: ws://localhost:${port}`);
