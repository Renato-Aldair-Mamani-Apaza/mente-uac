import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'app_theme.dart';

class PantallaVideollamadaSos extends StatefulWidget {
  final String identidadEstudiante;
  final String psicologoNombre;
  final String especialidad;
  final String salaId;

  const PantallaVideollamadaSos({
    super.key,
    required this.identidadEstudiante,
    this.psicologoNombre = 'Guardia SOS • Bienestar UAC',
    this.especialidad = 'Atención Psicológica Inmediata',
    required this.salaId,
  });

  @override
  State<PantallaVideollamadaSos> createState() =>
      _PantallaVideollamadaSosState();
}

class _PantallaVideollamadaSosState extends State<PantallaVideollamadaSos> {
  late final String _urlSala;
  String? _mensajeEstado;

  @override
  void initState() {
    super.initState();
    final salaLimpia = widget.salaId.trim().isEmpty
        ? 'MenteUAC-SOS-General'
        : widget.salaId.trim();
    final nombreCodificado = Uri.encodeComponent(widget.identidadEstudiante);
    _urlSala =
        'https://meet.ffmuc.net/$salaLimpia#userInfo.displayName="$nombreCodificado"&config.disableDeepLinking=true&config.prejoinPageEnabled=false&config.startWithAudioMuted=false&config.startWithVideoMuted=false';
  }

  void _abrirSalaSegura() {
    if (!kIsWeb) {
      setState(() {
        _mensajeEstado =
            'La apertura directa de pestaña web está pensada para navegador.';
      });
      return;
    }

    try {
      final ventana = web.window.open(_urlSala, '_blank');
      setState(() {
        _mensajeEstado = ventana == null
            ? 'Safari bloqueó la pestaña automática. Toca el botón para abrir la sala.'
            : 'Se intentó abrir la sala en una nueva pestaña.';
      });
    } catch (_) {
      setState(() {
        _mensajeEstado =
            'No se pudo abrir la ventana automáticamente. Usa el botón.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: AppTheme.navyUac,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.psicologoNombre,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Sala Segura: ${widget.salaId}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.call_end, size: 18),
              label: const Text('Colgar'),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.green,
                      child: Icon(
                        Icons.videocam,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Sala de Emergencia SOS Lista',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sala ${widget.salaId} (${widget.especialidad}). Toca el botón de abajo para abrir la videollamada y conceder permisos de cámara y micrófono.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    if (_mensajeEstado != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _mensajeEstado!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.celesteUac,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _abrirSalaSegura,
                        icon: const Icon(Icons.open_in_new),
                        label: const Text(
                          'Abrir Videollamada Ahora',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}