import 'package:flutter/material.dart';

class SensorCicloVida extends StatefulWidget {
  final int contadorExterno;

  const SensorCicloVida({super.key, required this.contadorExterno});

  @override
  State<SensorCicloVida> createState() {
    print('1. createState() ejecutado -> mounted pasará a true');
    return _SensorCicloVidaState();
  }
}

class _SensorCicloVidaState extends State<SensorCicloVida> {
  int _clicksInternos = 0;

  @override
  void initState() {
    super.initState();
    print('2. initState() ejecutado (UNA VEZ) -> mounted: $mounted');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    print('3. didChangeDependencies() ejecutado -> Theme/MediaQuery listos');
  }

  @override
  void didUpdateWidget(covariant SensorCicloVida oldWidget) {
    super.didUpdateWidget(oldWidget);
    print(
      '5. didUpdateWidget() ejecutado -> anterior: ${oldWidget.contadorExterno}, nuevo: ${widget.contadorExterno}',
    );
  }

  @override
  Widget build(BuildContext context) {
    print('4. build() ejecutado -> reconstruyendo UI');
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      color: cs.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Monitor del Ciclo de Vida (StatefulWidget)',
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Clicks internos (setState): $_clicksInternos | Citas padre: ${widget.contadorExterno}',
              style: tt.bodySmall,
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _clicksInternos++;
                });
              },
              child: const Text('Disparar setState()'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void deactivate() {
    print('6. deactivate() ejecutado -> retirado temporalmente del árbol');
    super.deactivate();
  }

  @override
  void dispose() {
    print('7. dispose() ejecutado (DEFINITIVO) -> liberando recursos');
    super.dispose();
  }
}