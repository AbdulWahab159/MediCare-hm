const http = require('node:http');
const { DatabaseSync } = require('node:sqlite');
const db = new DatabaseSync(process.env.DB || 'hms.db');

const tables = {
  doctors: ['name', 'email', 'specialization', 'phone', 'experienceYears', 'consultationFee', 'bio', 'availableSlots'],
  patients: ['name', 'email', 'age', 'gender', 'phone', 'bloodGroup', 'address', 'medicalNotes'],
  appointments: ['doctorId', 'patientId', 'date', 'timeSlot', 'reason', 'status'],
  prescriptions: ['appointmentId', 'doctorId', 'patientId', 'date', 'diagnosis', 'medications', 'instructions'],
  bills: ['appointmentId', 'patientId', 'description', 'amount', 'date', 'status'],
};
const numbers = ['experienceYears', 'consultationFee', 'age', 'amount'];
for (const [t, cols] of Object.entries(tables)) {
  db.exec(`CREATE TABLE IF NOT EXISTS ${t}(id TEXT PRIMARY KEY, ${cols.map(c => `${c} ${numbers.includes(c) ? 'REAL' : 'TEXT'} NOT NULL`)})`);
}
db.exec(`CREATE UNIQUE INDEX IF NOT EXISTS slot ON appointments(doctorId, substr(date,1,10), timeSlot) WHERE status != 'cancelled'`);

http.createServer(async (req, res) => {
  const send = (code, data) => {
    res.writeHead(code, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*', 'Access-Control-Allow-Methods': 'GET,PUT' });
    res.end(JSON.stringify(data));
  };
  try {
    if (req.method === 'OPTIONS') return send(200, {});
    const [t, id] = req.url.split('/').filter(Boolean);
    if (!Object.hasOwn(tables, t)) return send(404, { error: 'Not found' });
    if (req.method === 'GET') return send(200, db.prepare(`SELECT * FROM ${t} ORDER BY rowid`).all());
    if (req.method !== 'PUT' || !id) return send(405, { error: 'Not allowed' });
    let raw = '';
    for await (const chunk of req) raw += chunk;
    const body = JSON.parse(raw), cols = tables[t];
    db.prepare(`INSERT INTO ${t}(id, ${cols}) VALUES(?, ${cols.map(() => '?')})
      ON CONFLICT(id) DO UPDATE SET ${cols.map(c => `${c}=excluded.${c}`)}`)
      .run(decodeURIComponent(id), ...cols.map(c => body[c] ?? null));
    send(200, {});
  } catch (e) {
    send(400, { error: e.message });
  }
}).listen(3000, () => console.log('HMS server on http://localhost:3000'));
