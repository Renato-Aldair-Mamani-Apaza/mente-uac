import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'datos_clinicos.dart';

typedef JsonMap = Map<String, dynamic>;

class ApiService {
  static const String _hostDefecto = String.fromEnvironment(
    'API_HOST',
    defaultValue: '172.20.10.10',
  );

  static String? _hostManual;

  static void configurarHost(String host) {
    final limpio = host.trim();
    _hostManual = limpio.isEmpty ? null : limpio;
  }

  static String get baseUrl {
    if (_hostManual != null && _hostManual!.isNotEmpty) {
      return 'http://$_hostManual/mente_uac/api.php';
    }
    if (kIsWeb) {
      final hostWeb = Uri.base.host.trim();
      if (hostWeb.isNotEmpty &&
          hostWeb != 'localhost' &&
          hostWeb != '127.0.0.1') {
        return 'http://$hostWeb/mente_uac/api.php';
      }
    }
    return 'http://$_hostDefecto/mente_uac/api.php';
  }

  static final List<JsonMap> _calificacionesLocales = [];

  static Uri _endpoint(String accion, [Map<String, String>? query]) {
    final base = Uri.parse('$baseUrl?accion=$accion');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {'accion': accion, ...query});
  }

  static JsonMap _decodeObject(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! JsonMap) {
      throw const FormatException('Respuesta inválida del servidor.');
    }
    return decoded;
  }

  static UsuarioAutenticado _usuarioDesdeJson(JsonMap usuario) {
    return UsuarioAutenticado(
      codigo: usuario['codigo']?.toString() ?? '',
      correo: usuario['correo']?.toString() ?? '',
      clave: usuario['clave']?.toString() ?? '',
      rol: usuario['rol']?.toString() ?? '',
      nombreReal: usuario['nombreReal']?.toString() ?? '',
      aliasDefault: usuario['aliasDefault']?.toString() ?? '',
      psicologoId: usuario['psicologoId']?.toString(),
    );
  }

  static Future<UsuarioAutenticado?> login({
    required String credencial,
    required String clave,
    required String rolEsperado,
  }) async {
    try {
      final response = await http.post(
        _endpoint('login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'credencial': credencial,
          'clave': clave,
          'rolEsperado': rolEsperado,
        }),
      );

      if (response.statusCode != 200) return null;

      final data = _decodeObject(response);
      if (data['ok'] != true || data['usuario'] is! JsonMap) {
        return null;
      }

      final user = _usuarioDesdeJson(data['usuario'] as JsonMap);
      AuthServiceLocal.sesionActual = user;
      return user;
    } on Exception catch (error) {
      debugPrint('Error login servidor: $error');
      return AuthServiceLocal.validarLogin(
        credencial: credencial,
        clave: clave,
        rolEsperado: rolEsperado,
      );
    }
  }

  static Future<String?> registrar({
    required String nombreReal,
    required String codigo,
    required String correo,
    required String clave,
    required String rol,
  }) async {
    try {
      final response = await http.post(
        _endpoint('registro'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombreReal': nombreReal,
          'codigo': codigo,
          'correo': correo,
          'clave': clave,
          'rol': rol,
        }),
      );

      final data = _decodeObject(response);
      if (response.statusCode != 200 || data['ok'] != true) {
        return data['error']?.toString() ?? 'Error al registrar cuenta.';
      }
      if (data['usuario'] is! JsonMap) {
        return 'El servidor no devolvió los datos de la cuenta registrada.';
      }

      final usuario = _usuarioDesdeJson(data['usuario'] as JsonMap);
      AuthServiceLocal.usuariosRegistrados.add(usuario);
      AuthServiceLocal.sesionActual = usuario;
      return null;
    } on Exception catch (error) {
      debugPrint('Error registro servidor: $error');
      return AuthServiceLocal.registrarUsuario(
        nombreReal: nombreReal,
        codigo: codigo,
        correo: correo,
        clave: clave,
        rol: rol,
      );
    }
  }

  static Future<void> sincronizarUsuariosDesdeServidor() async {
    try {
      final response = await http.get(_endpoint('usuarios'));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          AuthServiceLocal.usuariosRegistrados
            ..clear()
            ..addAll(
              decoded.whereType<JsonMap>().map(_usuarioDesdeJson),
            );
        }
      }
    } on Exception catch (error) {
      debugPrint('Error sincronizando usuarios: $error');
    }
  }

  static Future<String> enviarAlertaSos({
    required String alias,
    required String mensaje,
    double? latitud,
    double? longitud,
  }) async {
    final ts = DateTime.now().millisecondsSinceEpoch.toString();
    final sufijo = ts.length > 6 ? ts.substring(ts.length - 6) : ts;
    final salaGenerada = 'MenteUAC-SOS-$sufijo';
    try {
      final response = await http.post(
        _endpoint('sos'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'alias': alias,
          'mensaje': mensaje,
          'salaVideo': salaGenerada,
          'latitud': latitud,
          'longitud': longitud,
        }),
      );

      if (response.statusCode == 200) {
        final data = _decodeObject(response);
        if (data['ok'] == true) {
          return data['salaVideo']?.toString() ?? salaGenerada;
        }
      }
    } on Exception catch (error) {
      debugPrint('Error al registrar alerta SOS en PHP: $error');
    }
    return salaGenerada;
  }

  static Future<List<JsonMap>> obtenerAlertasSos() async {
    try {
      final response = await http.get(_endpoint('alertas_sos'));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.whereType<JsonMap>().toList();
        }
      }
    } on Exception catch (error) {
      debugPrint('Error al obtener alertas SOS: $error');
    }
    return [];
  }

  static Future<void> marcarSosAtendido(String id) async {
    try {
      await http.post(
        _endpoint('atender_sos'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': id}),
      );
    } on Exception catch (error) {
      debugPrint('Error al marcar SOS como atendido: $error');
    }
  }

  static Future<bool> limpiarSosAtendidos() async {
    try {
      final response = await http.post(
        _endpoint('limpiar_sos_atendidos'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = _decodeObject(response);
        return data['ok'] == true;
      }
    } on Exception catch (error) {
      debugPrint('Error al limpiar SOS atendidos: $error');
    }
    return false;
  }

  static Future<bool> limpiarTodoSos() async {
    try {
      final response = await http.post(
        _endpoint('limpiar_todo_sos'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = _decodeObject(response);
        return data['ok'] == true;
      }
    } on Exception catch (error) {
      debugPrint('Error al limpiar historial SOS: $error');
    }
    return false;
  }

  static Future<bool> enviarCalificacionPsicologo({
    required String psicologoId,
    required String psicologoNombre,
    required String estudianteAlias,
    required int puntuacion,
    required String comentario,
  }) async {
    final ahora = DateTime.now();
    final fechaCorta =
        '${ahora.day.toString().padLeft(2, '0')}/${ahora.month.toString().padLeft(2, '0')} ${ahora.hour.toString().padLeft(2, '0')}:${ahora.minute.toString().padLeft(2, '0')}';

    final registroLocal = <String, dynamic>{
      'id': ahora.millisecondsSinceEpoch,
      'psicologoId': psicologoId,
      'psicologoNombre': psicologoNombre,
      'estudianteAlias': estudianteAlias,
      'puntuacion': puntuacion.clamp(1, 5),
      'comentario': comentario.trim(),
      'fecha': fechaCorta,
    };

    try {
      final response = await http.post(
        _endpoint('calificar_psicologo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(registroLocal),
      );
      if (response.statusCode == 200) {
        final data = _decodeObject(response);
        if (data['ok'] == true) {
          _calificacionesLocales.insert(0, registroLocal);
          return true;
        }
      }
    } on Exception catch (error) {
      debugPrint('Error al enviar calificación: $error');
    }

    _calificacionesLocales.insert(0, registroLocal);
    return true;
  }

  static Future<List<JsonMap>> obtenerCalificacionesPsicologo({
    String? psicologoId,
  }) async {
    try {
      final query = (psicologoId != null && psicologoId.isNotEmpty)
          ? {'psicologoId': psicologoId}
          : null;
      final response = await http.get(
        _endpoint('calificaciones_psicologo', query),
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded.whereType<JsonMap>().toList();
        }
      }
    } on Exception catch (error) {
      debugPrint('Error al obtener calificaciones: $error');
    }

    if (psicologoId == null || psicologoId.isEmpty) {
      return List<JsonMap>.from(_calificacionesLocales);
    }
    return _calificacionesLocales
        .where((c) => c['psicologoId']?.toString() == psicologoId)
        .toList();
  }
}