import 'package:flutter/material.dart';
import 'alerta_sos_sheet.dart';
import 'app_layout.dart';
import 'app_theme.dart';
import 'datos_clinicos.dart';
import 'fondo_uac_interactivo.dart';
import 'login_screen.dart';
import 'pantalla_opciones.dart';
import 'pantalla_phq9.dart';
import 'pantalla_profesional.dart';
import 'sensor_ciclo_vida.dart';

class PantallaPerfil extends StatefulWidget {
  final VoidCallback onAlternarTema;
  final bool esOscuro;

  const PantallaPerfil({
    super.key,
    required this.onAlternarTema,
    required this.esOscuro,
  });

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  int _indiceTab = 0;
  bool _mostrarMonitorCiclo = false;
  int _citasReservadas = 1;
  String _resultadoPhq9 = 'Leve (5/27) - Estable';

  bool _modoAnonimo = true;
  late String _aliasAnonimo =
      AuthServiceLocal.sesionActual?.aliasDefault ?? 'Estudiante #UAC-4829';
  late final String _nombreReal =
      AuthServiceLocal.sesionActual?.nombreReal ?? 'Alex Quispe Mamani';
  late final String _codigoEstudiante =
      AuthServiceLocal.sesionActual?.codigo ?? '021100452A';

  String get _identidadActiva => _modoAnonimo ? _aliasAnonimo : _nombreReal;

  void _cerrarSesion() {
    AuthServiceLocal.sesionActual = null;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          onAlternarTema: widget.onAlternarTema,
          esOscuro: Theme.of(context).brightness == Brightness.dark,
        ),
      ),
      (route) => false,
    );
  }

  Future<void> _abrirTestPhq9() async {
    final resultado = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const PantallaPhq9()),
    );

    if (!mounted) return;
    if (resultado != null) {
      setState(() {
        _resultadoPhq9 = resultado;
      });
    }
  }

  void _abrirAlertaSos() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AlertaSosSheet(
        identidadEstudiante: _identidadActiva,
      ),
    );
  }

  void _abrirOpciones() {
    final esOscuroActual = Theme.of(context).brightness == Brightness.dark;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PantallaOpciones(
          esOscuro: esOscuroActual,
          onAlternarTema: widget.onAlternarTema,
          modoAnonimo: _modoAnonimo,
          onCambiarModoAnonimo: (nuevoValor) {
            setState(() => _modoAnonimo = nuevoValor);
          },
          aliasActual: _aliasAnonimo,
          nombreReal: _nombreReal,
          onRegenerarAlias: (nuevoAlias) {
            setState(() => _aliasAnonimo = nuevoAlias);
          },
          onLimpiarHistorial: () {
            setState(() {
              _resultadoPhq9 = 'Sin evaluaciones registradas';
              _citasReservadas = 0;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final esOscuroActual = Theme.of(context).brightness == Brightness.dark;

    final titulos = [
      'MenteUAC • Bienestar',
      'MenteUAC • Profesional',
      _modoAnonimo ? 'MenteUAC • Espacio Anónimo' : 'MenteUAC • Mi Perfil',
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.navyUac,
        foregroundColor: Colors.white,
        title: Text(
          titulos[_indiceTab],
          style: tt.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: _abrirOpciones,
            tooltip: 'Configuración',
          ),
        ],
      ),
      body: FondoUacInteractivo(
        esOscuro: esOscuroActual,
        child: SafeArea(
          child: IndexedStack(
            index: _indiceTab,
            children: [
              _buildTabBienestar(cs, tt),
              PantallaProfesional(
                citasActuales: _citasReservadas,
                aliasEstudiante: _identidadActiva,
                onAgendarCita: () {
                  setState(() => _citasReservadas++);
                },
              ),
              _buildTabPerfilAnonimo(cs, tt),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirAlertaSos,
        backgroundColor: cs.error,
        foregroundColor: cs.onError,
        icon: const Icon(Icons.emergency),
        label: const Text('SOS'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceTab,
        onDestinationSelected: (nuevoIndice) {
          setState(() => _indiceTab = nuevoIndice);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Bienestar',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'Profesional',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield),
            label: 'Mi Espacio',
          ),
        ],
      ),
    );
  }

  Widget _buildTabBienestar(ColorScheme cs, TextTheme tt) {
    final layout = AppLayout.of(context);

    return SingleChildScrollView(
      padding: layout.paddingPantalla,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navyUac, AppTheme.azulUac],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navyUac.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _modoAnonimo
                          ? Icons.verified_user_outlined
                          : Icons.person_pin_outlined,
                      size: 20,
                      color: AppTheme.celesteUac,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _modoAnonimo
                          ? 'Sesión 100% Confidencial'
                          : 'Sesión con Identidad Visible',
                      style: tt.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _modoAnonimo
                      ? 'Bienvenido(a) a tu espacio seguro'
                      : 'Hola, $_nombreReal',
                  style: tt.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _modoAnonimo
                      ? 'Tus autoevaluaciones y consultas se gestionan de forma anónima bajo el código $_aliasAnonimo.'
                      : 'Tus mensajes y citas mostrarán tu nombre institucional ($_nombreReal). Puedes activar el anonimato en Ajustes.',
                  style: tt.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.assignment_turned_in, color: cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Autoevaluación PHQ-9',
                          style: tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Último resultado registrado: $_resultadoPhq9',
                    style: tt.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _abrirTestPhq9,
                    icon: const Icon(Icons.psychology),
                    label: Text(
                      _modoAnonimo
                          ? 'Realizar Test Anónimo'
                          : 'Realizar Test como $_nombreReal',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                backgroundColor: cs.secondaryContainer,
                child: Icon(
                  Icons.support_agent,
                  color: cs.onSecondaryContainer,
                ),
              ),
              title: Text(
                'Equipo Psicológico UAC (4 Especialistas)',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Elige según tu necesidad y agenda en horarios disponibles',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                setState(() => _indiceTab = 1);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabPerfilAnonimo(ColorScheme cs, TextTheme tt) {
    final layout = AppLayout.of(context);

    return SingleChildScrollView(
      padding: layout.paddingPantalla,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          layout.esMobil
              ? _buildCabeceraMobil(layout, cs, tt)
              : _buildCabeceraTablet(layout, cs, tt),
          const SizedBox(height: 24),
          _buildEtiquetas(cs, tt),
          const SizedBox(height: 20),
          Card(
            child: SwitchListTile(
              secondary: Icon(
                _modoAnonimo
                    ? Icons.visibility_off_outlined
                    : Icons.person_outline,
                color: cs.primary,
              ),
              title: Text(
                _modoAnonimo
                    ? 'Enviar mensajes en Modo Anónimo'
                    : 'Enviar mensajes con mi Nombre Real',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                _modoAnonimo
                    ? 'Remitente actual: $_aliasAnonimo'
                    : 'Remitente actual: $_nombreReal',
              ),
              value: _modoAnonimo,
              onChanged: (val) => setState(() => _modoAnonimo = val),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bitácora de Bienestar',
                    style: tt.titleMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tamizaje (PHQ-9): $_resultadoPhq9',
                    style: tt.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Citas agendadas: $_citasReservadas',
                    style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _modoAnonimo
                        ? 'Nota: Ningún dato personal o código universitario es expuesto mientras el modo anónimo esté activo.'
                        : 'Nota: Tu nombre real ($_nombreReal) será visible para el psicólogo en tus próximas citas y mensajes.',
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _mostrarMonitorCiclo = !_mostrarMonitorCiclo;
              });
            },
            icon: const Icon(Icons.bug_report_outlined),
            label: Text(
              _mostrarMonitorCiclo
                  ? 'Desmontar Sensor Ciclo de Vida (S12)'
                  : 'Montar Sensor Ciclo de Vida (S12)',
            ),
          ),
          if (_mostrarMonitorCiclo) ...[
            const SizedBox(height: 12),
            SensorCicloVida(contadorExterno: _citasReservadas),
          ],
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _cerrarSesion,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión y volver al acceso'),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildCabeceraMobil(
    AppLayout layout,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.navyUac.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: layout.radioAvatar,
            backgroundColor: AppTheme.celesteUac,
            child: Icon(
              _modoAnonimo
                  ? Icons.visibility_off_outlined
                  : Icons.person_outline,
              size: layout.radioAvatar,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _identidadActiva,
            style: tt.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _modoAnonimo
                ? 'Perfil Anónimo Protegido • Comunidad UAC'
                : 'Estudiante UAC • Cód. $_codigoEstudiante',
            style: tt.bodyMedium?.copyWith(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCabeceraTablet(
    AppLayout layout,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.navyUac.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: layout.radioAvatar,
            backgroundColor: AppTheme.celesteUac,
            child: Icon(
              _modoAnonimo
                  ? Icons.visibility_off_outlined
                  : Icons.person_outline,
              size: layout.radioAvatar,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _identidadActiva,
                  style: tt.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _modoAnonimo
                      ? 'Identidad Anónima Cifrada • Comunidad Estudiantil UAC'
                      : 'Identidad Institucional Verificada • Cód. $_codigoEstudiante',
                  style: tt.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEtiquetas(ColorScheme cs, TextTheme tt) {
    final etiquetas = [
      _modoAnonimo ? 'Anonimato Activo' : 'Identidad Visible',
      'Gestión de Estrés',
      'Mindfulness UAC',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: etiquetas.map((etiqueta) {
        return Chip(
          backgroundColor: cs.secondaryContainer,
          label: Text(
            etiqueta,
            style: tt.labelMedium?.copyWith(
              color: cs.onSecondaryContainer,
            ),
          ),
        );
      }).toList(),
    );
  }
}