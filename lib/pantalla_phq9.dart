import 'package:flutter/material.dart';
import 'app_layout.dart';

class PantallaPhq9 extends StatefulWidget {
  const PantallaPhq9({super.key});

  @override
  State<PantallaPhq9> createState() => _PantallaPhq9State();
}

class _PantallaPhq9State extends State<PantallaPhq9> {
  final List<String> _preguntas = const [
    '1. Poco interés o placer en hacer cosas.',
    '2. Se ha sentido decaído(a), deprimido(a) o sin esperanzas.',
    '3. Dificultad para quedarse o permanecer dormido(a), o dormir demasiado.',
    '4. Se ha sentido cansado(a) o con poca energía.',
    '5. Sin apetito o ha comido en exceso.',
    '6. Se ha sentido mal con usted mismo(a) o que es un fracaso.',
    '7. Dificultad para concentrarse en actividades (leer, estudiar, ver TV).',
    '8. Moverse o hablar tan lento que otros lo notan, o lo contrario (inquietud).',
    '9. Pensamientos de que estaría mejor muerto(a) o de lastimarse.',
  ];

  final List<String> _opciones = const [
    'Nunca (0)',
    'Varios días (1)',
    'Más de la mitad de los días (2)',
    'Casi todos los días (3)',
  ];

  late final List<int?> _respuestas;

  @override
  void initState() {
    super.initState();
    _respuestas = List<int?>.filled(_preguntas.length, null);
  }

  int get _puntajeTotal =>
      _respuestas.fold(0, (suma, val) => suma + (val ?? 0));

  bool get _formularioCompleto => !_respuestas.contains(null);

  bool get _alertaItem9 => (_respuestas[8] ?? 0) >= 1;

  String _obtenerNivelSeveridad(int puntaje) {
    if (puntaje <= 4) return 'Mínimo / Estable';
    if (puntaje <= 9) return 'Leve';
    if (puntaje <= 14) return 'Moderado';
    if (puntaje <= 19) return 'Moderadamente severo';
    return 'Severo';
  }

  void _evaluarYFinalizar() {
    final total = _puntajeTotal;
    final nivel = _obtenerNivelSeveridad(total);
    final requiereAtencionPrioritaria = total >= 10 || _alertaItem9;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final tt = Theme.of(ctx).textTheme;

        return AlertDialog(
          title: Text('Resultado Anónimo PHQ-9', style: tt.titleLarge),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Puntaje obtenido: $total / 27',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text('Nivel estimado: $nivel', style: tt.bodyLarge),
              const SizedBox(height: 12),
              if (requiereAtencionPrioritaria)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Recomendación UAC: Puedes agendar una consulta anónima con la Ps. Dra. Valeria Mendoza o activar el botón SOS.',
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Text(
                  'Resultado guardado bajo tu alias anónimo. Continúa cuidando tu bienestar.',
                  style: tt.bodyMedium,
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop('$nivel ($total/27)');
              },
              child: const Text('Guardar Anónimamente'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final layout = AppLayout.of(context);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final respondidas = _respuestas.where((e) => e != null).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Test Anónimo PHQ-9', style: tt.titleLarge),
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: respondidas / _preguntas.length,
              backgroundColor: cs.surfaceContainerHighest,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Evaluación 100% anónima. Durante las últimas 2 semanas, ¿con qué frecuencia ha sentido lo siguiente? ($respondidas/9)',
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: layout.paddingPantalla,
                itemCount: _preguntas.length,
                itemBuilder: (context, index) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _preguntas[index],
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: List.generate(_opciones.length, (valor) {
                              final seleccionado =
                                  _respuestas[index] == valor;
                              return ChoiceChip(
                                label: Text(_opciones[valor]),
                                selected: seleccionado,
                                onSelected: (_) {
                                  setState(() {
                                    _respuestas[index] = valor;
                                  });
                                },
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _formularioCompleto ? _evaluarYFinalizar : null,
                  icon: const Icon(Icons.lock_outline),
                  label: Text(
                    _formularioCompleto
                        ? 'Ver Resultado Anónimo ($_puntajeTotal pts)'
                        : 'Responde las 9 preguntas para evaluar',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}