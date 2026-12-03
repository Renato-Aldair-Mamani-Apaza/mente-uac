import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'pantalla_videollamada_sos.dart';

class AlertaSosSheet extends StatefulWidget {
  final String identidadEstudiante;

  const AlertaSosSheet({
    super.key,
    required this.identidadEstudiante,
  });

  @override
  State<AlertaSosSheet> createState() => _AlertaSosSheetState();
}

class _AlertaSosSheetState extends State<AlertaSosSheet> {
  final _motivoCtrl = TextEditingController(
    text: 'Necesito contención emocional inmediata.',
  );
  bool _conectando = false;
  String _estadoConexion = 'Obteniendo ubicación...';
  String? _estadoUbicacion;

  @override
  void dispose() {
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<Position?> _obtenerUbicacionActual() async {
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo && !kIsWeb) {
        _estadoUbicacion = 'Activa el GPS/ubicación en tu dispositivo.';
        return null;
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        _estadoUbicacion = 'Permiso de ubicación denegado en el navegador.';
        return null;
      }

      final timeout = kIsWeb
          ? const Duration(seconds: 5)
          : const Duration(seconds: 8);

      try {
        final posicion = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(timeout);

        _estadoUbicacion =
            'Ubicación adjuntada (${posicion.latitude.toStringAsFixed(5)}, ${posicion.longitude.toStringAsFixed(5)}).';
        return posicion;
      } catch (_) {
        try {
          final posicionRed = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
            ),
          ).timeout(timeout);

          _estadoUbicacion =
              'Ubicación aproximada adjuntada (${posicionRed.latitude.toStringAsFixed(5)}, ${posicionRed.longitude.toStringAsFixed(5)}).';
          return posicionRed;
        } catch (errorWeb) {
          if (!kIsWeb) {
            final ultimaPosicion = await Geolocator.getLastKnownPosition();
            if (ultimaPosicion != null) {
              _estadoUbicacion = 'Última ubicación conocida adjuntada.';
              return ultimaPosicion;
            }
          }
          _estadoUbicacion = kIsWeb
              ? 'En conexión HTTP local el navegador puede bloquear o demorar el GPS ($errorWeb).'
              : 'No se pudo obtener ubicación: $errorWeb';
          return null;
        }
      }
    } catch (error) {
      _estadoUbicacion = 'Error al solicitar ubicación: $error';
      return null;
    }
  }

  Future<void> _iniciarVideollamadaSos() async {
    setState(() {
      _conectando = true;
      _estadoConexion = 'Obteniendo ubicación y enviando alerta...';
      _estadoUbicacion = null;
    });

    final posicion = await _obtenerUbicacionActual();
    if (!mounted) return;
    setState(() => _estadoConexion = 'Creando sala SOS segura...');

    try {
      final salaId = await ApiService.enviarAlertaSos(
        alias: widget.identidadEstudiante,
        mensaje: _motivoCtrl.text.trim().isEmpty
            ? 'Solicitó apoyo inmediato SOS.'
            : _motivoCtrl.text.trim(),
        latitud: posicion?.latitude,
        longitud: posicion?.longitude,
      );

      if (!mounted) return;
      final mensajeSnack = _estadoUbicacion ??
          (posicion == null
              ? 'La alerta SOS fue enviada, pero no incluyó ubicación GPS.'
              : 'Alerta SOS enviada con ubicación GPS.');
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.push(
        MaterialPageRoute(
          builder: (_) => PantallaVideollamadaSos(
            identidadEstudiante: widget.identidadEstudiante,
            salaId: salaId,
          ),
        ),
      );

      messenger.showSnackBar(
        SnackBar(content: Text(mensajeSnack)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _conectando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo enviar la alerta SOS: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: cs.errorContainer,
                child: Icon(Icons.emergency, color: cs.error),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Canal Prioritario SOS • UAC',
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: cs.error,
                      ),
                    ),
                    Text(
                      'Identidad activa: ${widget.identidadEstudiante}',
                      style: tt.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Al activar este canal se notificará al psicólogo de guardia y se abrirá una sala privada de audio y video. Si autorizas el GPS, también se compartirá tu ubicación.',
            style: tt.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _motivoCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Breve mensaje para el psicólogo de guardia',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _conectando ? null : _iniciarVideollamadaSos,
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.video_call),
            label: Text(
              _conectando ? _estadoConexion : 'Conectar Videollamada SOS Ahora',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          if (_estadoUbicacion != null) ...[
            const SizedBox(height: 8),
            Text(
              _estadoUbicacion!,
              style: tt.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.navyUac.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Línea Nacional de Emergencia en Salud Mental: 113 (Opción 5) • Atención 24/7 gratuita.',
              style: TextStyle(fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}