import 'dart:math';
import 'package:flutter/material.dart';

class PsicologoInfo {
  final String id;
  final String nombre;
  final String especialidad;
  final String enfoqueIdeal;
  final String colegiatura;
  final String sede;
  final double calificacion;
  final int resenas;
  final IconData icono;
  final Color colorAcento;
  final String descripcion;

  const PsicologoInfo({
    required this.id,
    required this.nombre,
    required this.especialidad,
    required this.enfoqueIdeal,
    required this.colegiatura,
    required this.sede,
    required this.calificacion,
    required this.resenas,
    required this.icono,
    required this.colorAcento,
    required this.descripcion,
  });
}

class HorarioAlerta {
  final String id;
  final String psicologoId;
  final String psicologoNombre;
  final String fecha;
  final String hora;
  final String modalidad;
  String estado; // 'Disponible', 'Reservada'
  String? estudianteAlias;
  bool alertaActiva;

  HorarioAlerta({
    required this.id,
    required this.psicologoId,
    required this.psicologoNombre,
    required this.fecha,
    required this.hora,
    required this.modalidad,
    this.estado = 'Disponible',
    this.estudianteAlias,
    this.alertaActiva = true,
  });
}

class RepositorioClinico {
  static const List<PsicologoInfo> psicologos = [
    PsicologoInfo(
      id: 'psi_1',
      nombre: 'Ps. Dra. Valeria Mendoza Ríos',
      especialidad: 'Ansiedad Académica y Estrés',
      enfoqueIdeal: 'Ideal para exámenes parciales, tesis y sobrecarga',
      colegiatura: 'C.Ps.P. 34892',
      sede: 'Sede Larapa • Pab. B-204',
      calificacion: 4.9,
      resenas: 68,
      icono: Icons.psychology,
      colorAcento: Color(0xFF00A8E8),
      descripcion:
          'Especialista en Terapia Cognitivo-Conductual (TCC) y Mindfulness para regulación emocional ante evaluaciones universitarias.',
    ),
    PsicologoInfo(
      id: 'psi_2',
      nombre: 'Ps. Mg. Carlos Huamán Quispe',
      especialidad: 'Intervención en Crisis y Estado de Ánimo',
      enfoqueIdeal: 'Ideal para agotamiento severo, tristeza o alerta SOS',
      colegiatura: 'C.Ps.P. 29410',
      sede: 'Sede Larapa • Bienestar Central',
      calificacion: 4.8,
      resenas: 54,
      icono: Icons.health_and_safety_outlined,
      colorAcento: Color(0xFF194D84),
      descripcion:
          'Enfoque en primeros auxilios psicológicos, acompañamiento en episodios depresivos y contención inmediata.',
    ),
    PsicologoInfo(
      id: 'psi_3',
      nombre: 'Ps. Lic. Andrea Soto Cárdenas',
      especialidad: 'Orientación Vocacional y Adaptación',
      enfoqueIdeal: 'Ideal para cachimbos, cambio de carrera y hábitos',
      colegiatura: 'C.Ps.P. 41205',
      sede: 'Sede Qollana • Tópico Psicopedagógico',
      calificacion: 4.9,
      resenas: 42,
      icono: Icons.explore_outlined,
      colorAcento: Color(0xFF009688),
      descripcion:
          'Acompañamiento en proyecto de vida universitaria, organización del tiempo y adaptación a la vida académica.',
    ),
    PsicologoInfo(
      id: 'psi_4',
      nombre: 'Ps. Mg. Diego Paredes Ticona',
      especialidad: 'Autoestima, Vínculos y Habilidades Sociales',
      enfoqueIdeal: 'Ideal para ansiedad social, familia y confianza personal',
      colegiatura: 'C.Ps.P. 37618',
      sede: 'Atención Virtual • Telepsicología UAC',
      calificacion: 4.7,
      resenas: 39,
      icono: Icons.diversity_1_outlined,
      colorAcento: Color(0xFF5C6BC0),
      descripcion:
          'Terapia humanista centrada en fortalecimiento de identidad, comunicación asertiva y bienestar interpersonal.',
    ),
  ];

  static final List<HorarioAlerta> horarios = [
    HorarioAlerta(
      id: 'h_1',
      psicologoId: 'psi_1',
      psicologoNombre: 'Ps. Dra. Valeria Mendoza Ríos',
      fecha: 'Mañana, 01 Dic',
      hora: '10:00 AM',
      modalidad: 'Videollamada Segura',
      estado: 'Reservada',
      estudianteAlias: 'Estudiante #UAC-4829',
      alertaActiva: true,
    ),
    HorarioAlerta(
      id: 'h_2',
      psicologoId: 'psi_1',
      psicologoNombre: 'Ps. Dra. Valeria Mendoza Ríos',
      fecha: 'Jueves, 03 Dic',
      hora: '03:30 PM',
      modalidad: 'Presencial • Larapa B-204',
      estado: 'Disponible',
      alertaActiva: true,
    ),
    HorarioAlerta(
      id: 'h_3',
      psicologoId: 'psi_2',
      psicologoNombre: 'Ps. Mg. Carlos Huamán Quispe',
      fecha: 'Mañana, 01 Dic',
      hora: '04:00 PM',
      modalidad: 'Presencial • Bienestar Central',
      estado: 'Disponible',
      alertaActiva: true,
    ),
    HorarioAlerta(
      id: 'h_4',
      psicologoId: 'psi_3',
      psicologoNombre: 'Ps. Lic. Andrea Soto Cárdenas',
      fecha: 'Viernes, 04 Dic',
      hora: '11:00 AM',
      modalidad: 'Videollamada Segura',
      estado: 'Disponible',
      alertaActiva: true,
    ),
    HorarioAlerta(
      id: 'h_5',
      psicologoId: 'psi_4',
      psicologoNombre: 'Ps. Mg. Diego Paredes Ticona',
      fecha: 'Sábado, 05 Dic',
      hora: '09:30 AM',
      modalidad: 'Telepsicología UAC',
      estado: 'Disponible',
      alertaActiva: true,
    ),
  ];
}

class UsuarioAutenticado {
  final String codigo;
  final String correo;
  final String clave;
  final String rol; // 'estudiante' o 'psicologo'
  final String nombreReal;
  final String aliasDefault;
  final String? psicologoId;

  const UsuarioAutenticado({
    required this.codigo,
    required this.correo,
    required this.clave,
    required this.rol,
    required this.nombreReal,
    required this.aliasDefault,
    this.psicologoId,
  });
}

class AuthServiceLocal {
  static UsuarioAutenticado? sesionActual;

  static final List<UsuarioAutenticado> usuariosRegistrados = [
    const UsuarioAutenticado(
      codigo: '021100452A',
      correo: '021100452a@uandina.edu.pe',
      clave: '123',
      rol: 'estudiante',
      nombreReal: 'Alex Quispe Mamani',
      aliasDefault: 'Estudiante #UAC-4829',
    ),
    const UsuarioAutenticado(
      codigo: 'PSI-01',
      correo: 'vmendoza@uandina.edu.pe',
      clave: '123',
      rol: 'psicologo',
      nombreReal: 'Ps. Dra. Valeria Mendoza Ríos',
      aliasDefault: 'Ps. Dra. Valeria Mendoza Ríos',
      psicologoId: 'psi_1',
    ),
    const UsuarioAutenticado(
      codigo: 'PSI-02',
      correo: 'chuaman@uandina.edu.pe',
      clave: '123',
      rol: 'psicologo',
      nombreReal: 'Ps. Mg. Carlos Huamán Quispe',
      aliasDefault: 'Ps. Mg. Carlos Huamán Quispe',
      psicologoId: 'psi_2',
    ),
  ];

  static UsuarioAutenticado? validarLogin({
    required String credencial,
    required String clave,
    required String rolEsperado,
  }) {
    final input = credencial.trim().toLowerCase();
    for (final u in usuariosRegistrados) {
      final coincideUsuario =
          u.codigo.toLowerCase() == input || u.correo.toLowerCase() == input;
      if (u.rol == rolEsperado && coincideUsuario && u.clave == clave) {
        sesionActual = u;
        return u;
      }
    }
    return null;
  }

  static String? registrarUsuario({
    required String nombreReal,
    required String codigo,
    required String correo,
    required String clave,
    required String rol,
  }) {
    final codLimpio = codigo.trim();
    final correoLimpio = correo.trim().toLowerCase();

    final yaExiste = usuariosRegistrados.any(
      (u) =>
          u.codigo.toLowerCase() == codLimpio.toLowerCase() ||
          u.correo.toLowerCase() == correoLimpio,
    );

    if (yaExiste) {
      return 'El código o correo institucional ya está registrado.';
    }

    final numeroAleatorio = 1000 + Random().nextInt(9000);
    final nuevoUsuario = UsuarioAutenticado(
      codigo: codLimpio,
      correo: correoLimpio,
      clave: clave.trim(),
      rol: rol,
      nombreReal: nombreReal.trim(),
      aliasDefault: rol == 'estudiante'
          ? 'Estudiante #UAC-$numeroAleatorio'
          : nombreReal.trim(),
      psicologoId: rol == 'psicologo' ? 'psi_1' : null,
    );

    usuariosRegistrados.add(nuevoUsuario);
    sesionActual = nuevoUsuario;
    return null;
  }
}