const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = 3000;
const DB_FILE = path.join(__dirname, 'db_menteuac.json');

app.use(cors());
app.use(express.json());

// Datos iniciales por defecto si aún no existe db_menteuac.json
const datosIniciales = {
  usuarios: [
    {
      codigo: '021100452A',
      correo: '021100452a@uandina.edu.pe',
      clave: '123',
      rol: 'estudiante',
      nombreReal: 'Alex Quispe Mamani',
      aliasDefault: 'Estudiante #UAC-4829',
      psicologoId: null,
    },
    {
      codigo: 'PSI-01',
      correo: 'vmendoza@uandina.edu.pe',
      clave: '123',
      rol: 'psicologo',
      nombreReal: 'Ps. Dra. Valeria Mendoza Ríos',
      aliasDefault: 'Ps. Dra. Valeria Mendoza Ríos',
      psicologoId: 'psi_1',
    },
    {
      codigo: 'PSI-02',
      correo: 'chuaman@uandina.edu.pe',
      clave: '123',
      rol: 'psicologo',
      nombreReal: 'Ps. Mg. Carlos Huamán Quispe',
      aliasDefault: 'Ps. Mg. Carlos Huamán Quispe',
      psicologoId: 'psi_2',
    },
  ],
  horarios: [
    {
      id: 'h_1',
      psicologoId: 'psi_1',
      psicologoNombre: 'Ps. Dra. Valeria Mendoza Ríos',
      fecha: 'Mañana, 01 Dic',
      hora: '10:00 AM',
      modalidad: 'Videollamada Segura',
      estado: 'Reservada',
      estudianteAlias: 'Estudiante #UAC-4829',
      alertaActiva: true,
    },
    {
      id: 'h_2',
      psicologoId: 'psi_1',
      psicologoNombre: 'Ps. Dra. Valeria Mendoza Ríos',
      fecha: 'Jueves, 03 Dic',
      hora: '03:30 PM',
      modalidad: 'Presencial • Larapa B-204',
      estado: 'Disponible',
      estudianteAlias: null,
      alertaActiva: true,
    },
  ],
  alertasSos: [],
  evaluacionesPhq9: [],
};

function leerDB() {
  if (!fs.existsSync(DB_FILE)) {
    fs.writeFileSync(DB_FILE, JSON.stringify(datosIniciales, null, 2));
  }
  return JSON.parse(fs.readFileSync(DB_FILE, 'utf8'));
}

function guardarDB(data) {
  fs.writeFileSync(DB_FILE, JSON.stringify(data, null, 2));
}

// 1. Verificar estado del servidor
app.get('/', (req, res) => {
  res.json({ ok: true, mensaje: 'Servidor MenteUAC activo en puerto 3000' });
});

// 2. Listar usuarios registrados (útil para inspeccionar en el navegador)
app.get('/api/usuarios', (req, res) => {
  const db = leerDB();
  res.json(db.usuarios);
});

// 3. Login institucional
app.post('/api/login', (req, res) => {
  const { credencial, clave, rolEsperado } = req.body;
  const db = leerDB();
  const input = (credencial || '').trim().toLowerCase();

  const usuario = db.usuarios.find(
    (u) =>
      u.rol === rolEsperado &&
      (u.codigo.toLowerCase() === input || u.correo.toLowerCase() === input) &&
      u.clave === clave
  );

  if (!usuario) {
    return res.status(401).json({
      ok: false,
      error: `Credenciales inválidas para el rol de ${rolEsperado.toUpperCase()}.`,
    });
  }

  res.json({ ok: true, usuario });
});

// 4. Registro dinámico de nuevos estudiantes o psicólogos
app.post('/api/registro', (req, res) => {
  const { nombreReal, codigo, correo, clave, rol } = req.body;
  const db = leerDB();

  const codLimpio = (codigo || '').trim();
  const correoLimpio = (correo || '').trim().toLowerCase();

  const existe = db.usuarios.some(
    (u) =>
      u.codigo.toLowerCase() === codLimpio.toLowerCase() ||
      u.correo.toLowerCase() === correoLimpio
  );

  if (existe) {
    return res.status(400).json({
      ok: false,
      error: 'El código o correo institucional ya está registrado.',
    });
  }

  const numAleatorio = Math.floor(1000 + Math.random() * 9000);
  const nuevoUsuario = {
    codigo: codLimpio,
    correo: correoLimpio,
    clave: (clave || '').trim(),
    rol,
    nombreReal: (nombreReal || '').trim(),
    aliasDefault:
      rol === 'estudiante'
        ? `Estudiante #UAC-${numAleatorio}`
        : (nombreReal || '').trim(),
    psicologoId: rol === 'psicologo' ? 'psi_1' : null,
  };

  db.usuarios.push(nuevoUsuario);
  guardarDB(db);

  res.json({ ok: true, usuario: nuevoUsuario });
});

// 5. Sincronizar horarios y citas
app.get('/api/horarios', (req, res) => {
  const db = leerDB();
  res.json(db.horarios);
});

app.post('/api/horarios', (req, res) => {
  const db = leerDB();
  const nuevoHorario = {
    id: `h_${Date.now()}`,
    ...req.body,
  };
  db.horarios.unshift(nuevoHorario);
  guardarDB(db);
  res.json({ ok: true, horario: nuevoHorario });
});

app.put('/api/horarios/:id/reservar', (req, res) => {
  const db = leerDB();
  const horario = db.horarios.find((h) => h.id === req.params.id);
  if (!horario) return res.status(404).json({ ok: false });

  horario.estado = 'Reservada';
  horario.estudianteAlias = req.body.estudianteAlias;
  horario.alertaActiva = true;
  guardarDB(db);
  res.json({ ok: true, horario });
});

// 6. Alertas SOS en tiempo real
app.get('/api/sos', (req, res) => {
  const db = leerDB();
  res.json(db.alertasSos);
});

app.post('/api/sos', (req, res) => {
  const db = leerDB();
  const latitud = Number(req.body.latitud);
  const longitud = Number(req.body.longitud);
  const nuevaAlerta = {
    id: `sos_${Date.now()}`,
    alias: req.body.alias || 'Estudiante #UAC-Anon',
    mensaje: req.body.mensaje || 'Solicitó apoyo inmediato.',
    salaVideo: req.body.salaVideo || `MenteUAC-SOS-${Date.now()}`,
    latitud:
      req.body.latitud != null && Number.isFinite(latitud) ? latitud : null,
    longitud:
      req.body.longitud != null && Number.isFinite(longitud) ? longitud : null,
    fecha: new Date().toLocaleTimeString(),
    atendida: false,
  };
  db.alertasSos.unshift(nuevaAlerta);
  guardarDB(db);
  res.json({ ok: true, alerta: nuevaAlerta });
});

app.put('/api/sos/:id/atender', (req, res) => {
  const db = leerDB();
  const alerta = db.alertasSos.find((item) => item.id === req.params.id);
  if (!alerta) {
    return res.status(404).json({ ok: false, error: 'Alerta SOS no encontrada.' });
  }

  alerta.atendida = true;
  guardarDB(db);
  res.json({ ok: true, alerta });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`✅ Servidor MenteUAC corriendo en http://localhost:${PORT}`);
});