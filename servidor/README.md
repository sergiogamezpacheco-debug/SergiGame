# Servidor de salas (jugar por internet)

Reenvía mensajes entre los móviles de una sala. No guarda partidas ni datos de nadie. Hace falta solo para jugar desde redes
distintas: en la misma wifi el juego se conecta directamente.

Publicarlo en una cuenta propia de Cloudflare, desde un ordenador con Node.js:

1. Crear la cuenta en https://dash.cloudflare.com (el plan gratuito vale).
2. En esta carpeta: `npm install`, `npx wrangler login` y `npm run deploy`.
3. Al terminar escribe una dirección `https://sergigame-salas.<cuenta>.workers.dev`. Ponerla en
   `scripts/zombies/net/relay_config.gd` como `wss://...` y compilar. Aparece el botón POR INTERNET.

Probarlo sin publicar: `npm run dev` y las pruebas con `-- --salas=ws://127.0.0.1:8787`.
