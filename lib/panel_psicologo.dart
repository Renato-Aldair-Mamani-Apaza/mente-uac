import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_service.dart';
import 'app_theme.dart';
import 'datos_clinicos.dart';
import 'fondo_uac_interactivo.dart';
import 'login_screen.dart';
import 'pantalla_videollamada_sos.dart';

class PanelPsicologo extends StatefulWidget {
  final VoidCallback onAlternarTema;
  final bool esOscuro;

  const PanelPsicologo({
    super.key,
    required this.onAlternarTema,
    required this.esOscuro,
  });

  @override
  State<PanelPsicologo> createState() => _PanelPsicologoState();
}

class _PanelPsicologoState extends State<PanelPsicologo> {
  int _indiceTab = 0;
  List<JsonMap> _alertasSos = [];
  bool _cargandoAlertas = true;
  bool _limpiandoAlertas = false;
  String? _errorAlertas;
  final Set<String> _alertasNotificadasIds = {};
  bool _mostrandoDialogoSos = false;
  Timer? _timerAlertas;

  List<JsonMap> _calificaciones = [];
  bool _cargandoCalificaciones = true;

  String get _nombrePsicologo =>
      AuthServiceLocal.sesionActual?.nombreReal ??
      'Ps. Dra. Valeria Mendoza Ríos';

  String get _idPsicologo =>
      AuthServiceLocal.sesionActual?.psicologoId ?? 'psi_1';

  @override
  void initState() {
    super.initState();
    _cargarAlertasSos();
    _cargarCalificaciones();
    _timerAlertas = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        _cargarAlertasSos(silencioso: true);
        _cargarCalificaciones(silencioso: true);
      },
    );
  }

  @override
  void dispose() {
    _timerAlertas?.cancel();
    super.dispose();
  }

  Future<void> _cargarCalificaciones({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() => _cargandoCalificaciones = true);
    }
    try {
      final lista = await ApiService.obtenerCalificacionesPsicologo(
        psicologoId: _idPsicologo,
      );
      if (!mounted) return;
      setState(() {
        _calificaciones = lista;
        _cargandoCalificaciones = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() => _cargandoCalificaciones = false);
    }
  }

  double get _promedioCalificacion {
    if (_calificaciones.isEmpty) return 0;
    var suma = 0.0;
    for (final item in _calificaciones) {
      final punt = int.tryParse(item['puntuacion']?.toString() ?? '') ?? 0;
      suma += punt;
    }
    return suma / _calificaciones.length;
  }

  void _verificarNuevaAlertaSos(List<JsonMap> nuevasAlertas) {
    if (!mounted || _mostrandoDialogoSos) return;

    JsonMap? nuevaPendiente;
    for (final alerta in nuevasAlertas) {
      final id = alerta['id']?.toString() ?? '';
      final atendida = _estaAtendida(alerta['atendida']);
      if (id.isNotEmpty && !atendida && !_alertasNotificadasIds.contains(id)) {
        _alertasNotificadasIds.add(id);
        nuevaPendiente = alerta;
        break;
      }
    }

    if (nuevaPendiente == null) return;

    final alertaSeleccionada = nuevaPendiente;
    final alias =
        alertaSeleccionada['alias']?.toString() ?? 'Estudiante #UAC-Anon';
    final mensaje =
        alertaSeleccionada['mensaje']?.toString() ?? 'Solicitó apoyo SOS.';
    final sala = alertaSeleccionada['salaVideo']?.toString() ?? 'Sin sala';

    _mostrandoDialogoSos = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.emergency, color: Colors.redAccent),
            SizedBox(width: 8),
            Expanded(child: Text('¡Alerta SOS Entrante!')),
          ],
        ),
        content: Text(
          '$alias necesita atención inmediata:\n"$mensaje"\n\nSala: $sala',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Ver en lista'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _atenderVideollamadaSos(alertaSeleccionada);
            },
            icon: const Icon(Icons.video_call),
            label: const Text('Unirse a Videollamada'),
          ),
        ],
      ),
    ).whenComplete(() {
      if (mounted) {
        _mostrandoDialogoSos = false;
      }
    });
  }

  Future<void> _cargarAlertasSos({bool silencioso = false}) async {
    if (!silencioso && mounted) {
      setState(() => _cargandoAlertas = true);
    }
    try {
      final lista = await ApiService.obtenerAlertasSos();
      if (!mounted) return;
      setState(() {
        _alertasSos = lista;
        _errorAlertas = null;
        _cargandoAlertas = false;
      });
      _verificarNuevaAlertaSos(lista);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _errorAlertas = error.toString();
        _cargandoAlertas = false;
      });
      if (!silencioso) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudieron cargar las alertas SOS: $error'),
          ),
        );
      }
    }
  }

  Future<void> _limpiarHistorialSos({required bool soloAtendidos}) async {
    if (_limpiandoAlertas) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          soloAtendidos
              ? 'Limpiar alertas SOS atendidas'
              : 'Vaciar todo el historial SOS',
        ),
        content: Text(
          soloAtendidos
              ? 'Se eliminarán del historial las alertas SOS ya marcadas como atendidas.'
              : 'Se eliminarán todas las alertas SOS guardadas (incluidas las pendientes). ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: soloAtendidos ? AppTheme.azulUac : Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(soloAtendidos ? 'Limpiar atendidas' : 'Vaciar todo'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _limpiandoAlertas = true);

    final ok = soloAtendidos
        ? await ApiService.limpiarSosAtendidos()
        : await ApiService.limpiarTodoSos();

    if (!mounted) return;
    setState(() => _limpiandoAlertas = false);

    if (ok) {
      await _cargarAlertasSos(silencioso: true);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            soloAtendidos
                ? 'Alertas SOS atendidas eliminadas del historial.'
                : 'Historial de alertas SOS vaciado.',
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo limpiar el historial de alertas SOS.'),
        ),
      );
    }
  }

  Future<void> _atenderVideollamadaSos(JsonMap alerta) async {
    final salaId = alerta['salaVideo']?.toString() ?? 'MenteUAC-SOS-General';
    final idAlerta = alerta['id']?.toString() ?? '';
    final aliasEstudiante =
        alerta['alias']?.toString() ?? 'Estudiante #UAC-Anon';

    if (idAlerta.isNotEmpty) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await ApiService.marcarSosAtendido(idAlerta);
      } on Exception catch (error) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text('No se pudo actualizar la alerta SOS: $error'),
          ),
        );
        return;
      }
      await _cargarAlertasSos(silencioso: true);
    }

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PantallaVideollamadaSos(
          identidadEstudiante: _nombrePsicologo,
          psicologoNombre: 'Atendiendo a: $aliasEstudiante',
          especialidad: 'Guardia SOS • Sala Activa',
          salaId: salaId,
        ),
      ),
    );
  }

  bool _estaAtendida(dynamic value) =>
      value == true || value == 1 || value?.toString() == '1';

  Future<void> _abrirGoogleMaps(double latitud, double longitud) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': '$latitud,$longitud'},
    );
    try {
      final abierto = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!abierto && mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No se pudo abrir Google Maps.')),
        );
      }
    } on Exception catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo abrir Google Maps: $error')),
      );
    }
  }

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

  void _abrirModalNuevoHorario() {
    final fechaCtrl = TextEditingController(text: 'Viernes, 04 Dic');
    final horaCtrl = TextEditingController(text: '05:00 PM');
    String modalidadSeleccionada = 'Videollamada Segura';
    bool conAlerta = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                'Organizar Nuevo Horario de Atención',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navyUac,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Este horario aparecerá disponible para los estudiantes y activará una alerta recordatoria.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: fechaCtrl,
                decoration: InputDecoration(
                  labelText: 'Fecha (ej. Lunes, 07 Dic)',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: horaCtrl,
                decoration: InputDecoration(
                  labelText: 'Hora (ej. 10:30 AM)',
                  prefixIcon: const Icon(Icons.access_time),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: modalidadSeleccionada,
                decoration: InputDecoration(
                  labelText: 'Modalidad',
                  prefixIcon: const Icon(Icons.video_call_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Videollamada Segura',
                    child: Text('Videollamada Segura'),
                  ),
                  DropdownMenuItem(
                    value: 'Presencial • Larapa B-204',
                    child: Text('Presencial • Larapa B-204'),
                  ),
                  DropdownMenuItem(
                    value: 'Telepsicología UAC',
                    child: Text('Telepsicología UAC'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => modalidadSeleccionada = v);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activar alerta recordatoria'),
                subtitle: const Text('Notificar 15 min antes de la sesión'),
                value: conAlerta,
                onChanged: (val) => setModalState(() => conAlerta = val),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    RepositorioClinico.horarios.insert(
                      0,
                      HorarioAlerta(
                        id: 'h_${DateTime.now().millisecondsSinceEpoch}',
                        psicologoId: _idPsicologo,
                        psicologoNombre: _nombrePsicologo,
                        fecha: fechaCtrl.text.trim(),
                        hora: horaCtrl.text.trim(),
                        modalidad: modalidadSeleccionada,
                        estado: 'Disponible',
                        alertaActiva: conAlerta,
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Horario publicado y alerta configurada en tu agenda.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.alarm_add),
                label: const Text('Publicar Horario con Alerta'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOscuroActual = Theme.of(context).brightness == Brightness.dark;

    const titulos = [
      'MenteUAC • Evaluaciones y SOS',
      'MenteUAC • Horarios y Alertas',
      'MenteUAC • Perfil Profesional',
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.navyUac,
        foregroundColor: Colors.white,
        title: Text(
          titulos[_indiceTab],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () {
              _cargarAlertasSos();
              _cargarCalificaciones();
            },
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
          if (_indiceTab == 0)
            PopupMenuButton<String>(
              tooltip: 'Limpiar historial SOS',
              icon: _limpiandoAlertas
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.cleaning_services, color: Colors.white),
              onSelected: (opcion) {
                if (opcion == 'atendidos') {
                  _limpiarHistorialSos(soloAtendidos: true);
                } else if (opcion == 'todo') {
                  _limpiarHistorialSos(soloAtendidos: false);
                }
              },
              itemBuilder: (ctx) => const [
                PopupMenuItem<String>(
                  value: 'atendidos',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.done_all, color: AppTheme.azulUac),
                    title: Text('Limpiar SOS atendidos'),
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'todo',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_sweep, color: Colors.red),
                    title: Text('Vaciar todo el historial'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: FondoUacInteractivo(
        esOscuro: esOscuroActual,
        child: SafeArea(
          child: IndexedStack(
            index: _indiceTab,
            children: [
              _vistaAlertasYevaluaciones(esOscuroActual),
              _vistaAgendaCitas(esOscuroActual),
              _vistaPerfilYCalificaciones(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceTab,
        onDestinationSelected: (i) {
          setState(() => _indiceTab = i);
          if (i == 2) _cargarCalificaciones(silencioso: true);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Evaluaciones',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Horarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge),
            label: 'Mi Perfil',
          ),
        ],
      ),
    );
  }

  Widget _vistaAlertasYevaluaciones(bool esOscuro) {
    final pendientes =
        _alertasSos.where((a) => !_estaAtendida(a['atendida'])).toList();
    final tieneAtendidos =
        _alertasSos.any((a) => _estaAtendida(a['atendida']));

    return RefreshIndicator(
      onRefresh: () => _cargarAlertasSos(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navyUac, AppTheme.azulUac],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.psychology, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nombrePsicologo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'Bienestar Universitario UAC • Guardia SOS Activa',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Alertas SOS en Tiempo Real (${pendientes.length})',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: esOscuro ? Colors.white : AppTheme.navyUac,
                  ),
                ),
              ),
              if (_cargandoAlertas)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (_alertasSos.isNotEmpty)
                TextButton.icon(
                  onPressed: _limpiandoAlertas
                      ? null
                      : () => _limpiarHistorialSos(
                            soloAtendidos: tieneAtendidos,
                          ),
                  icon: const Icon(Icons.cleaning_services, size: 16),
                  label: Text(
                    tieneAtendidos ? 'Limpiar atendidos' : 'Limpiar historial',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_errorAlertas != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_off, color: Colors.orange),
                title: const Text('No se pudieron actualizar las alertas SOS'),
                subtitle: Text(_errorAlertas!),
                trailing: IconButton(
                  tooltip: 'Reintentar',
                  onPressed: () => _cargarAlertasSos(),
                  icon: const Icon(Icons.refresh),
                ),
              ),
            )
          else if (_alertasSos.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.verified_user, color: Colors.green),
                title: Text('Sin emergencias SOS activas'),
                subtitle: Text(
                  'Las solicitudes de videollamada SOS de los estudiantes aparecerán aquí automáticamente.',
                ),
              ),
            )
          else
            ..._alertasSos.map((alerta) {
              final atendida = _estaAtendida(alerta['atendida']);
              final sala = alerta['salaVideo']?.toString() ?? 'Sin sala';
              final lat = double.tryParse(alerta['latitud']?.toString() ?? '');
              final lng = double.tryParse(alerta['longitud']?.toString() ?? '');

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                color: atendida ? null : const Color(0xFFFFF2F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: atendida ? Colors.grey.shade300 : Colors.redAccent,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            atendida
                                ? Icons.check_circle_outline
                                : Icons.warning_amber_rounded,
                            color: atendida ? Colors.green : Colors.redAccent,
                            size: 28,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'SOS • ${alerta['alias']} (${alerta['fecha']})',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: atendida ? null : Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${alerta['mensaje']}\nSala: $sala',
                        style: TextStyle(
                          color: atendida ? null : Colors.black87,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: atendida
                                  ? AppTheme.azulUac
                                  : Colors.redAccent,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _atenderVideollamadaSos(alerta),
                            icon: const Icon(Icons.video_call, size: 18),
                            label: Text(atendida ? 'Reingresar' : 'Unirse'),
                          ),
                          if (lat != null &&
                              lng != null &&
                              lat.isFinite &&
                              lng.isFinite)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red.shade700,
                                side: BorderSide(color: Colors.red.shade300),
                              ),
                              onPressed: () => _abrirGoogleMaps(lat, lng),
                              icon: const Icon(Icons.location_on, size: 18),
                              label: const Text('Ver en Google Maps'),
                            )
                          else
                            const Chip(
                              avatar: Icon(Icons.location_off, size: 16),
                              label: Text(
                                'Sin coordenadas GPS',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 16),
          Text(
            'Últimos Tests PHQ-9 Recibidos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: esOscuro ? Colors.white : AppTheme.navyUac,
            ),
          ),
          const SizedBox(height: 8),
          _tarjetaPaciente(
            'Estudiante #UAC-4829',
            'Leve (5/27) • Estable',
            Colors.green,
            'Hoy, 16:10',
          ),
          _tarjetaPaciente(
            'Estudiante #UAC-9104',
            'Moderado (13/27) • Seguimiento',
            Colors.orange,
            'Hoy, 14:45',
          ),
          _tarjetaPaciente(
            'Estudiante #UAC-2058',
            'Severo (21/27) • Prioritario',
            Colors.redAccent,
            'Ayer, 19:20',
          ),
        ],
      ),
    );
  }

  Widget _tarjetaPaciente(
    String codigo,
    String diagnostico,
    Color colorEstado,
    String hora,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorEstado.withValues(alpha: 0.15),
          child: Icon(Icons.person_outline, color: colorEstado),
        ),
        title: Text(codigo, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(diagnostico),
        trailing: Text(hora, style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  Widget _vistaAgendaCitas(bool esOscuro) {
    final misHorarios = RepositorioClinico.horarios
        .where((h) => h.psicologoId == _idPsicologo)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Mis Horarios y Alertas',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: esOscuro ? Colors.white : AppTheme.navyUac,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _abrirModalNuevoHorario,
              icon: const Icon(Icons.add_alarm, size: 18),
              label: const Text('Nuevo Horario'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Organiza tus fechas de atención. Activa la campana para recibir alertas recordatorias.',
          style: TextStyle(
            fontSize: 12,
            color: esOscuro ? Colors.white70 : Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 12),
        ...misHorarios.map((h) {
          final reservada = h.estado == 'Reservada';
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: reservada
                    ? AppTheme.celesteUac.withValues(alpha: 0.2)
                    : Colors.green.withValues(alpha: 0.15),
                child: Icon(
                  reservada ? Icons.event_busy : Icons.event_available,
                  color: reservada ? AppTheme.celesteUac : Colors.green,
                ),
              ),
              title: Text(
                '${h.fecha} • ${h.hora}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                reservada
                    ? '${h.estudianteAlias} • ${h.modalidad}'
                    : 'Disponible • ${h.modalidad}',
              ),
              trailing: IconButton(
                tooltip: h.alertaActiva
                    ? 'Alerta activa (toca para silenciar)'
                    : 'Activar alerta',
                icon: Icon(
                  h.alertaActiva
                      ? Icons.notifications_active
                      : Icons.notifications_off_outlined,
                  color: h.alertaActiva ? Colors.amber.shade700 : Colors.grey,
                ),
                onPressed: () {
                  setState(() => h.alertaActiva = !h.alertaActiva);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        h.alertaActiva
                            ? 'Alerta activada para ${h.fecha} (${h.hora})'
                            : 'Alerta desactivada',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _vistaPerfilYCalificaciones() {
    final promedioTexto = _calificaciones.isEmpty
        ? 'Sin calificaciones'
        : '${_promedioCalificacion.toStringAsFixed(1)} / 5.0 (${_calificaciones.length})';

    return RefreshIndicator(
      onRefresh: () => _cargarCalificaciones(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.navyUac, AppTheme.azulUac],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navyUac.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: AppTheme.celesteUac,
                  child: Icon(Icons.psychology, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  _nombrePsicologo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Especialista en Psicología Clínica y Bienestar Universitario',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _badgeCabecera('C.Ps.P. 34892'),
                    _badgeCabecera('Sede Larapa UAC'),
                    _badgeCabecera('8 años exp.'),
                    _badgeCabecera('★ $promedioTexto'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumen de Atención y Reseñas',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Promedio actual: $promedioTexto'),
                  const SizedBox(height: 12),
                  if (_cargandoCalificaciones)
                    const Center(child: CircularProgressIndicator())
                  else if (_calificaciones.isEmpty)
                    const Text('Aún no hay calificaciones registradas.')
                  else
                    ..._calificaciones.map((cal) {
                      final punt = cal['puntuacion']?.toString() ?? '5';
                      final alias =
                          cal['estudianteAlias']?.toString() ?? 'Estudiante';
                      final comentario = cal['comentario']?.toString() ?? '';
                      final fecha = cal['fecha']?.toString() ?? '';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: Colors.amber.withValues(alpha: 0.2),
                          child: Text('★$punt'),
                        ),
                        title: Text('$alias • $fecha'),
                        subtitle:
                            comentario.isNotEmpty ? Text(comentario) : null,
                      );
                    }),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _cerrarSesion,
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      label: const Text(
                        'Cerrar sesión',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeCabecera(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
}