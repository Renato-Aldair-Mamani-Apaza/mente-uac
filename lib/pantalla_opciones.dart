import 'dart:math';
import 'package:flutter/material.dart';
import 'app_layout.dart';
import 'app_theme.dart';

class PantallaOpciones extends StatefulWidget {
  final bool esOscuro;
  final VoidCallback onAlternarTema;
  final bool modoAnonimo;
  final ValueChanged<bool> onCambiarModoAnonimo;
  final String aliasActual;
  final String nombreReal;
  final ValueChanged<String> onRegenerarAlias;
  final VoidCallback onLimpiarHistorial;

  const PantallaOpciones({
    super.key,
    required this.esOscuro,
    required this.onAlternarTema,
    required this.modoAnonimo,
    required this.onCambiarModoAnonimo,
    required this.aliasActual,
    required this.nombreReal,
    required this.onRegenerarAlias,
    required this.onLimpiarHistorial,
  });

  @override
  State<PantallaOpciones> createState() => _PantallaOpcionesState();
}

class _PantallaOpcionesState extends State<PantallaOpciones> {
  late bool _modoOscuroLocal;
  late bool _modoAnonimoLocal;
  late String _aliasLocal;
  bool _recordatorioDiario = true;
  bool _notificacionesDiscretas = true;
  bool _bloqueoPrivacidad = false;
  String _frecuenciaCheckIn = 'Noche (08:00 PM)';

  @override
  void initState() {
    super.initState();
    _modoOscuroLocal = widget.esOscuro;
    _modoAnonimoLocal = widget.modoAnonimo;
    _aliasLocal = widget.aliasActual;
  }

  void _generarNuevoCodigo() {
    final numero = 1000 + Random().nextInt(9000);
    final nuevoAlias = 'Estudiante #UAC-$numero';
    setState(() => _aliasLocal = nuevoAlias);
    widget.onRegenerarAlias(nuevoAlias);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nuevo identificador asignado: $nuevoAlias'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _confirmarBorradoDatos() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpiar historial confidencial'),
        content: const Text(
          'Se restablecerá tu último resultado PHQ-9 y el contador de citas locales en este dispositivo. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              widget.onLimpiarHistorial();
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Historial local restablecido de forma segura'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.navyUac,
        foregroundColor: Colors.white,
        title: Text(
          'Opciones y Ajustes',
          style: tt.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: layout.paddingPantalla,
          children: [
            // SECCIÓN 1: APARIENCIA (Tema Claro / Oscuro)
            Text(
              'Apariencia Visual',
              style: tt.titleSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                secondary: Icon(
                  _modoOscuroLocal ? Icons.light_mode : Icons.dark_mode,
                  color: cs.primary,
                ),
                title: Text(
                  _modoOscuroLocal ? 'Tema Claro' : 'Tema Oscuro',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  _modoOscuroLocal
                      ? 'Activado modo nocturno • Toca para volver al tema claro UAC'
                      : 'Activado tema claro UAC • Toca para reducir fatiga visual',
                ),
                value: _modoOscuroLocal,
                onChanged: (valor) {
                  setState(() => _modoOscuroLocal = valor);
                  widget.onAlternarTema();
                },
              ),
            ),
            const SizedBox(height: 20),

            // SECCIÓN 2: PRIVACIDAD Y ANONIMATO
            Text(
              'Privacidad y Seguridad',
              style: tt.titleSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      _modoAnonimoLocal
                          ? Icons.visibility_off_outlined
                          : Icons.person_outline,
                      color: cs.primary,
                    ),
                    title: Text(
                      _modoAnonimoLocal
                          ? 'Modo Anónimo Activado'
                          : 'Modo Anónimo Desactivado',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      _modoAnonimoLocal
                          ? 'Tus mensajes y citas usan tu alias oculto'
                          : 'Se mostrará tu nombre real (${widget.nombreReal})',
                    ),
                    value: _modoAnonimoLocal,
                    onChanged: (activo) {
                      setState(() => _modoAnonimoLocal = activo);
                      widget.onCambiarModoAnonimo(activo);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            activo
                                ? 'Identidad anónima activada: $_aliasLocal'
                                : 'Identidad visible activada: ${widget.nombreReal}',
                          ),
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.badge_outlined, color: cs.primary),
                    title: Text(
                      _modoAnonimoLocal
                          ? 'Alias Anónimo Actual'
                          : 'Identidad Visible Activa',
                    ),
                    subtitle: Text(
                      _modoAnonimoLocal ? _aliasLocal : widget.nombreReal,
                    ),
                    trailing: _modoAnonimoLocal
                        ? OutlinedButton(
                            onPressed: _generarNuevoCodigo,
                            child: const Text('Renovar'),
                          )
                        : const Chip(label: Text('Público')),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.lock_outline, color: cs.primary),
                    title: const Text('Bloqueo rápido de pantalla'),
                    subtitle: const Text(
                      'Solicitar PIN al minimizar la aplicación',
                    ),
                    value: _bloqueoPrivacidad,
                    onChanged: (val) {
                      setState(() => _bloqueoPrivacidad = val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SECCIÓN 3: BIENESTAR Y RECORDATORIOS
            Text(
              'Recordatorios de Autocuidado',
              style: tt.titleSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: cs.primary,
                    ),
                    title: const Text('Chequeo emocional diario'),
                    subtitle: Text(
                      _recordatorioDiario
                          ? 'Programado: $_frecuenciaCheckIn'
                          : 'Desactivado',
                    ),
                    value: _recordatorioDiario,
                    onChanged: (val) {
                      setState(() => _recordatorioDiario = val);
                    },
                  ),
                  if (_recordatorioDiario) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          'Mañana (09:00 AM)',
                          'Tarde (04:00 PM)',
                          'Noche (08:00 PM)',
                        ].map((horario) {
                          return ChoiceChip(
                            label: Text(horario),
                            selected: _frecuenciaCheckIn == horario,
                            onSelected: (_) {
                              setState(() => _frecuenciaCheckIn = horario);
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      Icons.visibility_off_outlined,
                      color: cs.primary,
                    ),
                    title: const Text('Notificaciones discretas'),
                    subtitle: const Text(
                      'Ocultar contenido sensible en pantalla bloqueada',
                    ),
                    value: _notificacionesDiscretas,
                    onChanged: (val) {
                      setState(() => _notificacionesDiscretas = val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // SECCIÓN 4: GESTIÓN DE DATOS LOCALES
            Text(
              'Datos del Dispositivo',
              style: tt.titleSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                leading: Icon(Icons.delete_sweep_outlined, color: cs.error),
                title: Text(
                  'Limpiar historial confidencial',
                  style: TextStyle(color: cs.error),
                ),
                subtitle: const Text(
                  'Elimina resultados PHQ-9 y registros locales',
                ),
                onTap: _confirmarBorradoDatos,
              ),
            ),
          ],
        ),
      ),
    );
  }
}