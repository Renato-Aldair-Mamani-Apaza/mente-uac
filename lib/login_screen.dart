import 'package:flutter/material.dart';
import 'api_service.dart';
import 'app_theme.dart';
import 'datos_clinicos.dart';
import 'fondo_uac_interactivo.dart';
import 'pantalla_perfil.dart';
import 'panel_psicologo.dart';

enum RolUsuario { estudiante, psicologo }

class LoginScreen extends StatefulWidget {
  final VoidCallback onAlternarTema;
  final bool esOscuro;

  const LoginScreen({
    super.key,
    required this.onAlternarTema,
    required this.esOscuro,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  RolUsuario _rolSeleccionado = RolUsuario.estudiante;
  final _usuarioCtrl = TextEditingController();
  final _claveCtrl = TextEditingController();
  bool _ocultarClave = true;
  bool _cargando = false;
  String? _mensajeError;

  @override
  void dispose() {
    _usuarioCtrl.dispose();
    _claveCtrl.dispose();
    super.dispose();
  }

  Future<void> _ingresar({bool modoDemo = false}) async {
    final rolTexto =
        _rolSeleccionado == RolUsuario.estudiante ? 'estudiante' : 'psicologo';

    final credencial = modoDemo
        ? (_rolSeleccionado == RolUsuario.estudiante
            ? '021100452A'
            : 'vmendoza@uandina.edu.pe')
        : _usuarioCtrl.text.trim();

    final clave = modoDemo ? '123' : _claveCtrl.text.trim();

    if (credencial.isEmpty || clave.isEmpty) {
      setState(() {
        _mensajeError = 'Ingresa tu código/correo institucional y contraseña.';
      });
      return;
    }

    setState(() {
      _cargando = true;
      _mensajeError = null;
    });

    final usuarioValido = await ApiService.login(
      credencial: credencial,
      clave: clave,
      rolEsperado: rolTexto,
    );

    if (!mounted) return;
    setState(() => _cargando = false);

    if (usuarioValido == null) {
      setState(() {
        _mensajeError =
            'Credenciales inválidas en MySQL para el rol de ${rolTexto.toUpperCase()}.';
      });
      return;
    }

    final esOscuroActual = Theme.of(context).brightness == Brightness.dark;

    if (_rolSeleccionado == RolUsuario.estudiante) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PantallaPerfil(
            onAlternarTema: widget.onAlternarTema,
            esOscuro: esOscuroActual,
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PanelPsicologo(
            onAlternarTema: widget.onAlternarTema,
            esOscuro: esOscuroActual,
          ),
        ),
      );
    }
  }

  Future<void> _mostrarUsuariosRegistrados() async {
    await ApiService.sincronizarUsuariosDesdeServidor();
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final lista = AuthServiceLocal.usuariosRegistrados;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Usuarios en MySQL (${lista.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navyUac,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Toca cualquier cuenta para autocompletar el acceso:',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: lista.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final u = lista[i];
                    final esEst = u.rol == 'estudiante';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.celesteUac.withValues(alpha: 0.15),
                        child: Icon(
                          esEst ? Icons.school : Icons.medical_services,
                          color: AppTheme.navyUac,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        u.nombreReal,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${u.rol.toUpperCase()} • ${u.codigo} / ${u.correo}\nClave: ${u.clave}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      isThreeLine: true,
                      onTap: () {
                        setState(() {
                          _rolSeleccionado = esEst
                              ? RolUsuario.estudiante
                              : RolUsuario.psicologo;
                          _usuarioCtrl.text = u.codigo;
                          _claveCtrl.text = u.clave;
                          _mensajeError = null;
                        });
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _abrirRegistro() {
    final nombreCtrl = TextEditingController();
    final codigoCtrl = TextEditingController();
    final correoCtrl = TextEditingController();
    final claveCtrl = TextEditingController();
    RolUsuario rolRegistro = _rolSeleccionado;
    String? errorRegistro;
    bool guardando = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final esEstReg = rolRegistro == RolUsuario.estudiante;
          final esOscuroModal = Theme.of(ctx).brightness == Brightness.dark;

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Crear Nueva Cuenta UAC',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: esOscuroModal ? Colors.white : AppTheme.navyUac,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Se guardará directamente en la base de datos MySQL.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<RolUsuario>(
                    segments: const [
                      ButtonSegment(
                        value: RolUsuario.estudiante,
                        label: Text('Estudiante'),
                        icon: Icon(Icons.school_outlined),
                      ),
                      ButtonSegment(
                        value: RolUsuario.psicologo,
                        label: Text('Psicólogo'),
                        icon: Icon(Icons.medical_services_outlined),
                      ),
                    ],
                    selected: {rolRegistro},
                    onSelectionChanged: (sel) {
                      setModalState(() {
                        rolRegistro = sel.first;
                        errorRegistro = null;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nombreCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nombres y Apellidos completos',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: codigoCtrl,
                    decoration: InputDecoration(
                      labelText: esEstReg
                          ? 'Código Universitario UAC (ej. 023100881C)'
                          : 'N° Colegiatura C.Ps.P. (ej. PSI-05)',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: correoCtrl,
                    decoration: InputDecoration(
                      labelText: 'Correo Institucional (@uandina.edu.pe)',
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: claveCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Crea una contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (errorRegistro != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorRegistro!,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: guardando
                        ? null
                        : () async {
                            if (nombreCtrl.text.trim().isEmpty ||
                                codigoCtrl.text.trim().isEmpty ||
                                correoCtrl.text.trim().isEmpty ||
                                claveCtrl.text.trim().isEmpty) {
                              setModalState(() {
                                errorRegistro = 'Completa todos los campos.';
                              });
                              return;
                            }

                            setModalState(() => guardando = true);
                            final rolStr =
                                esEstReg ? 'estudiante' : 'psicologo';
                            final error = await ApiService.registrar(
                              nombreReal: nombreCtrl.text,
                              codigo: codigoCtrl.text,
                              correo: correoCtrl.text,
                              clave: claveCtrl.text,
                              rol: rolStr,
                            );

                            if (!ctx.mounted) return;
                            setModalState(() => guardando = false);

                            if (error != null) {
                              setModalState(() => errorRegistro = error);
                              return;
                            }

                            Navigator.pop(ctx);
                            if (!mounted) return;
                            final esOscuroActual =
                                Theme.of(context).brightness == Brightness.dark;

                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => esEstReg
                                    ? PantallaPerfil(
                                        onAlternarTema: widget.onAlternarTema,
                                        esOscuro: esOscuroActual,
                                      )
                                    : PanelPsicologo(
                                        onAlternarTema: widget.onAlternarTema,
                                        esOscuro: esOscuroActual,
                                      ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.person_add),
                    label: Text(
                        guardando ? 'Guardando...' : 'Registrarme e Ingresar'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esEstudiante = _rolSeleccionado == RolUsuario.estudiante;
    final esOscuroActual = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: FondoUacInteractivo(
        esOscuro: esOscuroActual,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.shield_outlined,
                                color: Colors.white, size: 28),
                            SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MenteUAC',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  'Universidad Andina del Cusco',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _mostrarUsuariosRegistrados,
                              tooltip: 'Ver usuarios en MySQL',
                              icon: const Icon(
                                Icons.people_alt_outlined,
                                color: Colors.white,
                              ),
                            ),
                            IconButton(
                              onPressed: widget.onAlternarTema,
                              tooltip: esOscuroActual
                                  ? 'Cambiar a tema claro'
                                  : 'Cambiar a tema oscuro',
                              icon: Icon(
                                esOscuroActual
                                    ? Icons.light_mode
                                    : Icons.dark_mode_outlined,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: esOscuroActual
                                    ? const Color(0xFF091D38)
                                    : AppTheme.fondoClaroUac,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: esOscuroActual
                                      ? const Color(0xFF1E3A63)
                                      : AppTheme.bordeSuaveUac,
                                ),
                              ),
                              child: Row(
                                children: [
                                  _botonRol(
                                    titulo: 'Estudiante',
                                    icono: Icons.school_outlined,
                                    activo: esEstudiante,
                                    esOscuro: esOscuroActual,
                                    onTap: () => setState(() {
                                      _rolSeleccionado = RolUsuario.estudiante;
                                      _mensajeError = null;
                                    }),
                                  ),
                                  _botonRol(
                                    titulo: 'Psicólogo',
                                    icono: Icons.medical_services_outlined,
                                    activo: !esEstudiante,
                                    esOscuro: esOscuroActual,
                                    onTap: () => setState(() {
                                      _rolSeleccionado = RolUsuario.psicologo;
                                      _mensajeError = null;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              esEstudiante
                                  ? 'Portal de Bienestar Estudiantil'
                                  : 'Panel Clínico Especializado',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: esOscuroActual
                                    ? Colors.white
                                    : AppTheme.navyUac,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              esEstudiante
                                  ? 'Ingresa con tu código UAC o correo institucional.'
                                  : 'Acceso exclusivo para psicólogos acreditados UAC.',
                              style: TextStyle(
                                fontSize: 13,
                                color: esOscuroActual
                                    ? Colors.white70
                                    : Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _usuarioCtrl,
                              decoration: InputDecoration(
                                labelText: esEstudiante
                                    ? 'Código UAC o Correo (@uandina.edu.pe)'
                                    : 'Correo Institucional Psicólogo',
                                hintText: esEstudiante
                                    ? 'Ej. 021100452A'
                                    : 'Ej. vmendoza@uandina.edu.pe',
                                prefixIcon: Icon(
                                  esEstudiante
                                      ? Icons.badge_outlined
                                      : Icons.local_hospital_outlined,
                                  color: esOscuroActual
                                      ? AppTheme.celesteUac
                                      : AppTheme.azulUac,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _claveCtrl,
                              obscureText: _ocultarClave,
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: Icon(
                                  Icons.lock_outline,
                                  color: esOscuroActual
                                      ? AppTheme.celesteUac
                                      : AppTheme.azulUac,
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(_ocultarClave
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                  onPressed: () => setState(
                                      () => _ocultarClave = !_ocultarClave),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            if (_mensajeError != null) ...[
                              const SizedBox(height: 10),
                              Text(
                                _mensajeError!,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: _cargando ? null : () => _ingresar(),
                              icon: const Icon(Icons.login),
                              label: Text(
                                _cargando
                                    ? 'Verificando...'
                                    : (esEstudiante
                                        ? 'Ingresar como Estudiante'
                                        : 'Ingresar como Psicólogo'),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: _cargando
                                  ? null
                                  : () => _ingresar(modoDemo: true),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: esOscuroActual
                                    ? AppTheme.celesteUac
                                    : AppTheme.azulUac,
                                side: const BorderSide(
                                    color: AppTheme.celesteUac),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                esEstudiante
                                    ? 'Vista Rápida (Demo Estudiante)'
                                    : 'Vista Rápida (Demo Psicólogo)',
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: _abrirRegistro,
                              icon: const Icon(Icons.person_add_alt_1),
                              label: const Text(
                                  '¿No tienes cuenta? Regístrate aquí'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Toca el fondo para interactuar • Sesión 100% Confidencial',
                      style: TextStyle(
                        fontSize: 12,
                        color: esOscuroActual
                            ? Colors.white60
                            : AppTheme.navyUac.withValues(alpha: 0.7),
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

  Widget _botonRol({
    required String titulo,
    required IconData icono,
    required bool activo,
    required bool esOscuro,
    required VoidCallback onTap,
  }) {
    final colorFondoActivo =
        esOscuro ? AppTheme.celesteUac : AppTheme.navyUac;
    final colorTextoActivo =
        esOscuro ? AppTheme.navyUac : Colors.white;
    final colorTextoInactivo =
        esOscuro ? Colors.white70 : AppTheme.navyUac;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: activo ? colorFondoActivo : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icono,
                size: 18,
                color: activo ? colorTextoActivo : colorTextoInactivo,
              ),
              const SizedBox(width: 6),
              Text(
                titulo,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: activo ? colorTextoActivo : colorTextoInactivo,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}