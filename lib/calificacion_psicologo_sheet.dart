import 'package:flutter/material.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'datos_clinicos.dart';

Future<bool> mostrarModalCalificarPsicologo({
  required BuildContext context,
  required String psicologoId,
  required String psicologoNombre,
}) async {
  int estrellas = 5;
  final comentarioCtrl = TextEditingController();
  bool enviando = false;

  final resultado = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final aliasEstudiante = AuthServiceLocal.sesionActual?.aliasDefault ??
            AuthServiceLocal.sesionActual?.nombreReal ??
            'Estudiante #UAC-Anon';

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Calificar Atención Psicológica',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navyUac,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                psicologoNombre,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final valor = index + 1;
                  final activa = valor <= estrellas;
                  return IconButton(
                    iconSize: 36,
                    onPressed: enviando
                        ? null
                        : () => setModalState(() => estrellas = valor),
                    icon: Icon(
                      activa ? Icons.star_rounded : Icons.star_border_rounded,
                      color: activa ? Colors.amber.shade600 : Colors.grey,
                    ),
                  );
                }),
              ),
              Text(
                '$estrellas de 5 estrellas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: comentarioCtrl,
                maxLines: 3,
                maxLength: 280,
                decoration: InputDecoration(
                  labelText: 'Tu comentario (opcional)',
                  hintText:
                      'Comparte cómo fue la orientación, empatía o apoyo recibido...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: enviando
                    ? null
                    : () async {
                        setModalState(() => enviando = true);
                        final ok = await ApiService.enviarCalificacionPsicologo(
                          psicologoId: psicologoId,
                          psicologoNombre: psicologoNombre,
                          estudianteAlias: aliasEstudiante,
                          puntuacion: estrellas,
                          comentario: comentarioCtrl.text.trim(),
                        );
                        if (!ctx.mounted) return;
                        setModalState(() => enviando = false);
                        Navigator.pop(ctx, ok);
                      },
                icon: enviando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(enviando ? 'Guardando...' : 'Enviar Calificación'),
              ),
            ],
          ),
        );
      },
    ),
  );

  comentarioCtrl.dispose();
  return resultado == true;
}