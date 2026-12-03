import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'datos_clinicos.dart';

class PantallaProfesional extends StatefulWidget {
  final int citasActuales;
  final VoidCallback onAgendarCita;
  final String aliasEstudiante;

  const PantallaProfesional({
    super.key,
    required this.citasActuales,
    required this.onAgendarCita,
    this.aliasEstudiante = 'Estudiante #UAC-4829',
  });

  @override
  State<PantallaProfesional> createState() => _PantallaProfesionalState();
}

class _PantallaProfesionalState extends State<PantallaProfesional> {
  String _psicologoExpandidoId = 'psi_1';

  void _reservarHorario(HorarioAlerta horario) {
    setState(() {
      horario.estado = 'Reservada';
      horario.estudianteAlias = widget.aliasEstudiante;
      horario.alertaActiva = true;
    });
    widget.onAgendarCita();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Cita reservada con ${horario.psicologoNombre} (${horario.fecha} • ${horario.hora}). Alerta activada.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final misCitas = RepositorioClinico.horarios
        .where((h) =>
            h.estado == 'Reservada' &&
            h.estudianteAlias == widget.aliasEstudiante)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // SECCIÓN 1: MIS CITAS Y ALERTAS PROGRAMADAS
        Row(
          children: [
            const Icon(Icons.notifications_active, color: AppTheme.celesteUac),
            const SizedBox(width: 8),
            Text(
              'Mis Horarios y Alertas Activas (${misCitas.length})',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: esOscuro ? Colors.white : AppTheme.navyUac,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (misCitas.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.event_available, color: Colors.grey),
              title: Text('Aún no tienes citas reservadas'),
              subtitle: Text(
                'Elige un especialista abajo y selecciona uno de sus horarios disponibles.',
              ),
            ),
          )
        else
          ...misCitas.map(
            (cita) => Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppTheme.celesteUac, width: 1.2),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.celesteUac.withValues(alpha: 0.15),
                  child: Icon(
                    cita.alertaActiva
                        ? Icons.alarm_on
                        : Icons.alarm_off_outlined,
                    color: AppTheme.celesteUac,
                  ),
                ),
                title: Text(
                  '${cita.fecha} • ${cita.hora}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${cita.psicologoNombre}\n${cita.modalidad}'),
                isThreeLine: true,
                trailing: Switch(
                  value: cita.alertaActiva,
                  onChanged: (val) {
                    setState(() => cita.alertaActiva = val);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          val
                              ? 'Recordatorio activado para ${cita.fecha} (${cita.hora})'
                              : 'Recordatorio silenciado',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

        const SizedBox(height: 20),

        // SECCIÓN 2: EQUIPO DE 4 PSICÓLOGOS POR ESPECIALIDAD
        Text(
          'Especialistas Bienestar UAC (4)',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: esOscuro ? Colors.white : AppTheme.navyUac,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Selecciona al especialista más adecuado según lo que necesites hoy:',
          style: TextStyle(
            fontSize: 13,
            color: esOscuro ? Colors.white70 : Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 12),

        ...RepositorioClinico.psicologos.map((psi) {
          final estaExpandido = _psicologoExpandidoId == psi.id;
          final horariosDelPsi = RepositorioClinico.horarios
              .where((h) => h.psicologoId == psi.id)
              .toList();

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _psicologoExpandidoId = estaExpandido ? '' : psi.id;
                      });
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor:
                              psi.colorAcento.withValues(alpha: 0.15),
                          child: Icon(psi.icono,
                              color: psi.colorAcento, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                psi.nombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color:
                                      psi.colorAcento.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  psi.especialidad,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: psi.colorAcento,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                psi.enfoqueIdeal,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: esOscuro
                                      ? Colors.white70
                                      : Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.star_rounded,
                                      color: Colors.amber, size: 16),
                                  Text(
                                    ' ${psi.calificacion} (${psi.resenas}) • ${psi.sede}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          estaExpandido
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                        ),
                      ],
                    ),
                  ),
                  if (estaExpandido) ...[
                    const Divider(height: 20),
                    Text(
                      psi.descripcion,
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Horarios organizados por el especialista:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...horariosDelPsi.map((h) {
                      final disponible = h.estado == 'Disponible';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: esOscuro
                              ? const Color(0xFF091D38)
                              : AppTheme.fondoClaroUac,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: disponible
                                ? AppTheme.celesteUac.withValues(alpha: 0.5)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule,
                                size: 18, color: AppTheme.celesteUac),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${h.fecha} • ${h.hora}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13),
                                  ),
                                  Text(
                                    h.modalidad,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            disponible
                                ? FilledButton(
                                    onPressed: () => _reservarHorario(h),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                    ),
                                    child: const Text('Reservar'),
                                  )
                                : const Chip(
                                    label: Text('Reservada',
                                        style: TextStyle(fontSize: 11)),
                                  ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 60),
      ],
    );
  }
}