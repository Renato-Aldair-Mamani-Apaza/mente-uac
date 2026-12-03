<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type, Authorization");
header("Access-Control-Allow-Methods: GET, POST, PUT, OPTIONS");
header("Content-Type: application/json; charset=UTF-8");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

$conn = new mysqli("localhost", "root", "", "mente_uac");
$conn->set_charset("utf8mb4");

if ($conn->connect_error) {
    http_response_code(500);
    echo json_encode(["ok" => false, "error" => "Error de conexión MySQL"]);
    exit();
}

function asegurarColumna(mysqli $conn, string $tabla, string $columna, string $definicion): void {
    $sql = "SELECT COUNT(*) AS cnt FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = ?";
    $stmt = $conn->prepare($sql);
    if (!$stmt) return;
    $stmt->bind_param("ss", $tabla, $columna);
    $stmt->execute();
    $res = $stmt->get_result()->fetch_assoc();
    if ((int)($res['cnt'] ?? 0) === 0) {
        $conn->query("ALTER TABLE `$tabla` ADD COLUMN `$columna` $definicion");
    }
}

$conn->query("
CREATE TABLE IF NOT EXISTS calificaciones_psicologos (
  id INT AUTO_INCREMENT PRIMARY KEY,
  psicologo_id VARCHAR(50) NOT NULL,
  psicologo_nombre VARCHAR(120) DEFAULT NULL,
  estudiante_alias VARCHAR(80) NOT NULL,
  puntuacion INT NOT NULL,
  comentario TEXT DEFAULT NULL,
  fecha VARCHAR(30) NOT NULL,
  creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_psicologo (psicologo_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
");

$conn->query("
CREATE TABLE IF NOT EXISTS alertas_sos (
  id VARCHAR(60) PRIMARY KEY,
  alias VARCHAR(100) NOT NULL,
  mensaje TEXT NOT NULL,
  fecha VARCHAR(30) NOT NULL,
  atendida TINYINT(1) DEFAULT 0,
  sala_video VARCHAR(120) DEFAULT NULL,
  latitud DOUBLE DEFAULT NULL,
  longitud DOUBLE DEFAULT NULL,
  creado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
");

asegurarColumna($conn, "alertas_sos", "sala_video", "VARCHAR(120) DEFAULT NULL");
asegurarColumna($conn, "alertas_sos", "latitud", "DOUBLE DEFAULT NULL");
asegurarColumna($conn, "alertas_sos", "longitud", "DOUBLE DEFAULT NULL");
asegurarColumna($conn, "alertas_sos", "creado_en", "TIMESTAMP DEFAULT CURRENT_TIMESTAMP");

$conn->query("
CREATE TABLE IF NOT EXISTS llamadas_activas (
  id VARCHAR(60) PRIMARY KEY,
  sala_video VARCHAR(120) NOT NULL,
  origen_rol VARCHAR(30) NOT NULL,
  origen_id VARCHAR(80) DEFAULT NULL,
  origen_nombre VARCHAR(120) DEFAULT NULL,
  destino_rol VARCHAR(30) NOT NULL,
  destino_id VARCHAR(80) DEFAULT NULL,
  estado VARCHAR(30) NOT NULL DEFAULT 'timbrando',
  actualizado_en TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_destino (destino_rol, destino_id, estado),
  INDEX idx_sala (sala_video)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
");

$accion = $_GET['accion'] ?? '';
$rawBody = file_get_contents("php://input");
$input = json_decode($rawBody, true);
if (!is_array($input)) {
    $input = $_POST ?: [];
}

function normalizarCoordenada($val, float $min, float $max): ?float {
    if ($val === null || $val === '') return null;
    if (!is_numeric($val)) return null;
    $num = (float)$val;
    if (is_nan($num) || is_infinite($num) || $num < $min || $num > $max) return null;
    return $num;
}

if ($accion === 'usuarios') {
    $res = $conn->query("SELECT codigo, correo, clave, rol, nombre_real AS nombreReal, alias_default AS aliasDefault, psicologo_id AS psicologoId FROM usuarios");
    $lista = [];
    while ($row = $res->fetch_assoc()) $lista[] = $row;
    echo json_encode($lista);
}
elseif ($accion === 'login') {
    $cred = strtolower(trim($input['credencial'] ?? ''));
    $clave = trim($input['clave'] ?? '');
    $rol = strtolower(trim($input['rolEsperado'] ?? ''));

    $stmt = $conn->prepare("SELECT codigo, correo, clave, rol, nombre_real AS nombreReal, alias_default AS aliasDefault, psicologo_id AS psicologoId FROM usuarios WHERE LOWER(TRIM(rol)) = ? AND (LOWER(TRIM(codigo)) = ? OR LOWER(TRIM(correo)) = ?) AND TRIM(clave) = ? LIMIT 1");
    $stmt->bind_param("ssss", $rol, $cred, $cred, $clave);
    $stmt->execute();
    $res = $stmt->get_result();

    if ($user = $res->fetch_assoc()) {
        echo json_encode(["ok" => true, "usuario" => $user]);
    } else {
        http_response_code(401);
        echo json_encode(["ok" => false, "error" => "Credenciales inválidas para " . strtoupper($rol)]);
    }
}
elseif ($accion === 'registro') {
    $nombre = trim($input['nombreReal'] ?? '');
    $codigo = trim($input['codigo'] ?? '');
    $correo = strtolower(trim($input['correo'] ?? ''));
    $clave = trim($input['clave'] ?? '');
    $rol = strtolower(trim($input['rol'] ?? 'estudiante'));

    $alias = ($rol === 'estudiante') ? 'Estudiante #UAC-' . rand(1000, 9999) : $nombre;
    $psiId = ($rol === 'psicologo') ? 'psi_1' : null;

    $stmt = $conn->prepare("INSERT INTO usuarios (codigo, correo, clave, rol, nombre_real, alias_default, psicologo_id) VALUES (?, ?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("sssssss", $codigo, $correo, $clave, $rol, $nombre, $alias, $psiId);

    if ($stmt->execute()) {
        echo json_encode([
            "ok" => true,
            "usuario" => [
                "codigo" => $codigo,
                "correo" => $correo,
                "clave" => $clave,
                "rol" => $rol,
                "nombreReal" => $nombre,
                "aliasDefault" => $alias,
                "psicologoId" => $psiId
            ]
        ]);
    } else {
        http_response_code(400);
        echo json_encode(["ok" => false, "error" => "El código o correo ya está registrado."]);
    }
}
elseif ($accion === 'horarios' && $_SERVER['REQUEST_METHOD'] === 'GET') {
    $res = $conn->query("SELECT id, psicologo_id AS psicologoId, psicologo_nombre AS psicologoNombre, fecha, hora, modalidad, estado, estudiante_alias AS estudianteAlias, alerta_activa AS alertaActiva FROM horarios");
    $lista = [];
    while ($row = $res->fetch_assoc()) {
        $row['alertaActiva'] = (bool)$row['alertaActiva'];
        $lista[] = $row;
    }
    echo json_encode($lista);
}
elseif ($accion === 'crear_horario') {
    $id = 'h_' . time();
    $stmt = $conn->prepare("INSERT INTO horarios (id, psicologo_id, psicologo_nombre, fecha, hora, modalidad, estado, alerta_activa) VALUES (?, ?, ?, ?, ?, ?, 'Disponible', ?)");
    $alerta = ($input['alertaActiva'] ?? true) ? 1 : 0;
    $stmt->bind_param("ssssssi", $id, $input['psicologoId'], $input['psicologoNombre'], $input['fecha'], $input['hora'], $input['modalidad'], $alerta);
    $stmt->execute();
    echo json_encode(["ok" => true, "id" => $id]);
}
elseif ($accion === 'sos') {
    $id = 'sos_' . time() . '_' . rand(100, 999);
    $alias = trim((string)($input['alias'] ?? 'Estudiante #UAC-Anon'));
    $msg = trim((string)($input['mensaje'] ?? 'Solicitó apoyo inmediato.'));
    $sala = trim((string)($input['salaVideo'] ?? ('MenteUAC-SOS-' . rand(1000, 9999))));
    $lat = normalizarCoordenada($input['latitud'] ?? null, -90.0, 90.0);
    $lng = normalizarCoordenada($input['longitud'] ?? null, -180.0, 180.0);
    $fecha = date("H:i:s");

    $stmt = $conn->prepare("INSERT INTO alertas_sos (id, alias, mensaje, fecha, atendida, sala_video, latitud, longitud) VALUES (?, ?, ?, ?, 0, ?, ?, ?)");
    $stmt->bind_param("sssssdd", $id, $alias, $msg, $fecha, $sala, $lat, $lng);

    if ($stmt->execute()) {
        echo json_encode([
            "ok" => true,
            "id" => $id,
            "salaVideo" => $sala,
            "latitud" => $lat,
            "longitud" => $lng
        ]);
    } else {
        http_response_code(500);
        echo json_encode(["ok" => false, "error" => "No se pudo registrar la alerta SOS."]);
    }
}
elseif ($accion === 'alertas_sos') {
    $res = $conn->query("SELECT id, alias, mensaje, fecha, atendida, sala_video AS salaVideo, latitud, longitud FROM alertas_sos ORDER BY creado_en DESC, id DESC");
    $lista = [];
    while ($row = $res->fetch_assoc()) {
        $row['atendida'] = (bool)$row['atendida'];
        $row['latitud'] = ($row['latitud'] !== null) ? (float)$row['latitud'] : null;
        $row['longitud'] = ($row['longitud'] !== null) ? (float)$row['longitud'] : null;
        $lista[] = $row;
    }
    echo json_encode($lista);
}
elseif ($accion === 'atender_sos') {
    $id = trim((string)($input['id'] ?? ''));
    $stmt = $conn->prepare("UPDATE alertas_sos SET atendida = 1 WHERE id = ?");
    $stmt->bind_param("s", $id);
    $stmt->execute();
    echo json_encode(["ok" => true]);
}
elseif ($accion === 'limpiar_sos_atendidos') {
    $conn->query("DELETE FROM alertas_sos WHERE atendida = 1");
    echo json_encode(["ok" => true, "eliminados" => $conn->affected_rows]);
}
elseif ($accion === 'limpiar_todo_sos') {
    $conn->query("DELETE FROM alertas_sos");
    echo json_encode(["ok" => true, "eliminados" => $conn->affected_rows]);
}
elseif ($accion === 'iniciar_llamada') {
    $id = 'call_' . time() . '_' . rand(100, 999);
    $sala = trim((string)($input['salaVideo'] ?? ('MenteUAC-' . rand(100000, 999999))));
    $origenRol = strtolower(trim((string)($input['origenRol'] ?? 'estudiante')));
    $origenId = trim((string)($input['origenId'] ?? ''));
    $origenNombre = trim((string)($input['origenNombre'] ?? 'Usuario'));
    $destinoRol = strtolower(trim((string)($input['destinoRol'] ?? 'psicologo')));
    $destinoId = trim((string)($input['destinoId'] ?? ''));

    $stmt = $conn->prepare("INSERT INTO llamadas_activas (id, sala_video, origen_rol, origen_id, origen_nombre, destino_rol, destino_id, estado) VALUES (?, ?, ?, ?, ?, ?, ?, 'timbrando')");
    $stmt->bind_param("sssssss", $id, $sala, $origenRol, $origenId, $origenNombre, $destinoRol, $destinoId);

    if ($stmt->execute()) {
        echo json_encode([
            "ok" => true,
            "llamada" => [
                "id" => $id,
                "salaVideo" => $sala,
                "origenRol" => $origenRol,
                "origenId" => $origenId,
                "origenNombre" => $origenNombre,
                "destinoRol" => $destinoRol,
                "destinoId" => $destinoId,
                "estado" => "timbrando"
            ]
        ]);
    } else {
        http_response_code(500);
        echo json_encode(["ok" => false, "error" => "No se pudo iniciar la llamada."]);
    }
}
elseif ($accion === 'estado_llamada') {
    $rol = strtolower(trim((string)($_GET['rol'] ?? $input['rol'] ?? '')));
    $usuarioId = trim((string)($_GET['usuarioId'] ?? $input['usuarioId'] ?? ''));
    $sala = trim((string)($_GET['salaVideo'] ?? $input['salaVideo'] ?? ''));

    if ($sala !== '') {
        $stmt = $conn->prepare("SELECT id, sala_video AS salaVideo, origen_rol AS origenRol, origen_id AS origenId, origen_nombre AS origenNombre, destino_rol AS destinoRol, destino_id AS destinoId, estado FROM llamadas_activas WHERE sala_video = ? ORDER BY actualizado_en DESC LIMIT 1");
        $stmt->bind_param("s", $sala);
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        echo json_encode(["ok" => true, "llamada" => $row ?: null]);
    } elseif ($rol !== '') {
        if ($usuarioId !== '') {
            $stmt = $conn->prepare("SELECT id, sala_video AS salaVideo, origen_rol AS origenRol, origen_id AS origenId, origen_nombre AS origenNombre, destino_rol AS destinoRol, destino_id AS destinoId, estado FROM llamadas_activas WHERE LOWER(destino_rol) = ? AND (destino_id = '' OR destino_id IS NULL OR destino_id = ?) AND estado = 'timbrando' ORDER BY actualizado_en DESC LIMIT 1");
            $stmt->bind_param("ss", $rol, $usuarioId);
        } else {
            $stmt = $conn->prepare("SELECT id, sala_video AS salaVideo, origen_rol AS origenRol, origen_id AS origenId, origen_nombre AS origenNombre, destino_rol AS destinoRol, destino_id AS destinoId, estado FROM llamadas_activas WHERE LOWER(destino_rol) = ? AND estado = 'timbrando' ORDER BY actualizado_en DESC LIMIT 1");
            $stmt->bind_param("s", $rol);
        }
        $stmt->execute();
        $row = $stmt->get_result()->fetch_assoc();
        echo json_encode(["ok" => true, "llamada" => $row ?: null]);
    } else {
        http_response_code(400);
        echo json_encode(["ok" => false, "error" => "Falta parámetro rol o salaVideo."]);
    }
}
elseif ($accion === 'responder_llamada') {
    $id = trim((string)($input['id'] ?? ''));
    $sala = trim((string)($input['salaVideo'] ?? ''));
    $estado = strtolower(trim((string)($input['estado'] ?? 'aceptada')));
    if (!in_array($estado, ['aceptada', 'rechazada'], true)) {
        $estado = 'aceptada';
    }

    if ($id !== '') {
        $stmt = $conn->prepare("UPDATE llamadas_activas SET estado = ? WHERE id = ?");
        $stmt->bind_param("ss", $estado, $id);
        $stmt->execute();
    } elseif ($sala !== '') {
        $stmt = $conn->prepare("UPDATE llamadas_activas SET estado = ? WHERE sala_video = ?");
        $stmt->bind_param("ss", $estado, $sala);
        $stmt->execute();
    }
    echo json_encode(["ok" => true, "estado" => $estado]);
}
elseif ($accion === 'finalizar_llamada') {
    $id = trim((string)($input['id'] ?? ''));
    $sala = trim((string)($input['salaVideo'] ?? ''));

    if ($id !== '') {
        $stmt = $conn->prepare("UPDATE llamadas_activas SET estado = 'finalizada' WHERE id = ?");
        $stmt->bind_param("s", $id);
        $stmt->execute();
    } elseif ($sala !== '') {
        $stmt = $conn->prepare("UPDATE llamadas_activas SET estado = 'finalizada' WHERE sala_video = ?");
        $stmt->bind_param("s", $sala);
        $stmt->execute();
    }
    echo json_encode(["ok" => true, "estado" => "finalizada"]);
}
elseif ($accion === 'calificar_psicologo' && $_SERVER['REQUEST_METHOD'] === 'POST') {
    $psicologoId = trim($input['psicologoId'] ?? 'psi_1');
    $psicologoNombre = trim($input['psicologoNombre'] ?? '');
    $alias = trim($input['estudianteAlias'] ?? 'Estudiante #UAC-Anon');
    $puntuacion = (int)($input['puntuacion'] ?? 5);
    $comentario = trim($input['comentario'] ?? '');
    $fecha = trim($input['fecha'] ?? date("d/m H:i"));

    if ($puntuacion < 1) $puntuacion = 1;
    if ($puntuacion > 5) $puntuacion = 5;

    $stmt = $conn->prepare("INSERT INTO calificaciones_psicologos (psicologo_id, psicologo_nombre, estudiante_alias, puntuacion, comentario, fecha) VALUES (?, ?, ?, ?, ?, ?)");
    $stmt->bind_param("sssiss", $psicologoId, $psicologoNombre, $alias, $puntuacion, $comentario, $fecha);

    if ($stmt->execute()) {
        echo json_encode([
            "ok" => true,
            "id" => $conn->insert_id,
            "calificacion" => [
                "id" => $conn->insert_id,
                "psicologoId" => $psicologoId,
                "psicologoNombre" => $psicologoNombre,
                "estudianteAlias" => $alias,
                "puntuacion" => $puntuacion,
                "comentario" => $comentario,
                "fecha" => $fecha,
            ]
        ]);
    } else {
        http_response_code(500);
        echo json_encode(["ok" => false, "error" => "No se pudo guardar la calificación."]);
    }
}
elseif ($accion === 'calificaciones_psicologo' && $_SERVER['REQUEST_METHOD'] === 'GET') {
    $psicologoId = trim($_GET['psicologoId'] ?? '');

    if ($psicologoId !== '') {
        $stmt = $conn->prepare("SELECT id, psicologo_id AS psicologoId, psicologo_nombre AS psicologoNombre, estudiante_alias AS estudianteAlias, puntuacion, comentario, fecha FROM calificaciones_psicologos WHERE psicologo_id = ? ORDER BY id DESC");
        $stmt->bind_param("s", $psicologoId);
        $stmt->execute();
        $res = $stmt->get_result();
    } else {
        $res = $conn->query("SELECT id, psicologo_id AS psicologoId, psicologo_nombre AS psicologoNombre, estudiante_alias AS estudianteAlias, puntuacion, comentario, fecha FROM calificaciones_psicologos ORDER BY id DESC");
    }

    $lista = [];
    while ($row = $res->fetch_assoc()) {
        $row['puntuacion'] = (int)$row['puntuacion'];
        $lista[] = $row;
    }
    echo json_encode($lista);
}
else {
    http_response_code(400);
    echo json_encode(["ok" => false, "error" => "Acción no reconocida"]);
}
?>