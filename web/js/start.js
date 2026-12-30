// Starts the page inside the game.
import { page } from './main.js';
import { Room } from './sound.js';
import { Panel } from './panel.js';

const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'cdr_boombox';
const post = (name, data) => fetch(`https://${resource}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data ?? {}) }).then((r) => r.json()).catch(() => null);
const sound = () => { const ctx = new AudioContext({ latencyHint: 'playback' }); return { ctx, make: (time) => new Room(ctx, time, () => new Worker(new URL('./maker.js', import.meta.url), { type: 'module' })) }; };

page({ post, view: (act) => new Panel(document.body, act), sound });
