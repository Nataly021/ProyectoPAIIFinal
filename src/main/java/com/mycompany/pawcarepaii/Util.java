package com.mycompany.pawcarepaii;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.format.DateTimeFormatter;

public final class Util {

    private static final SecureRandom ALEATORIO = new SecureRandom();

    private static final DateTimeFormatter FORMATO_FECHA_HORA =
            DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private static final DateTimeFormatter FORMATO_FECHA =
            DateTimeFormatter.ofPattern("dd/MM/yyyy");

    private Util() {
    }

    public static String limpiar(String valor) {
        return valor == null ? "" : valor.trim();
    }

    public static String vacioANull(String valor) {
        return valor == null || valor.isBlank() ? null : valor;
    }

    public static int aEntero(String valor, int defecto) {
        try {
            return Integer.parseInt(limpiar(valor));
        } catch (NumberFormatException e) {
            return defecto;
        }
    }

    public static boolean correoValido(String correo) {
        return correo != null
                && correo.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");
    }

    // Convierte los caracteres especiales de HTML antes de imprimirlos
    public static String esc(String valor) {
        if (valor == null) {
            return "";
        }

        StringBuilder sb = new StringBuilder(valor.length() + 16);

        for (char c : valor.toCharArray()) {
            switch (c) {
                case '&':
                    sb.append("&amp;");
                    break;
                case '<':
                    sb.append("&lt;");
                    break;
                case '>':
                    sb.append("&gt;");
                    break;
                case '"':
                    sb.append("&quot;");
                    break;
                case '\'':
                    sb.append("&#39;");
                    break;
                default:
                    sb.append(c);
            }
        }

        return sb.toString();
    }

    public static String guion(String valor) {
        return valor == null || valor.isBlank() ? "-" : valor;
    }

    public static String fechaHora(Timestamp valor) {
        return valor == null ? "-"
                : valor.toLocalDateTime().format(FORMATO_FECHA_HORA);
    }

    public static String fecha(java.sql.Date valor) {
        return valor == null ? "-"
                : valor.toLocalDate().format(FORMATO_FECHA);
    }

    public static String sha256(String texto) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] hash = md.digest(
                    texto.getBytes(StandardCharsets.UTF_8));

            StringBuilder sb = new StringBuilder();

            for (byte b : hash) {
                sb.append(String.format("%02x", b));
            }

            return sb.toString();

        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    public static String tokenAleatorio() {
        byte[] bytes = new byte[32];
        ALEATORIO.nextBytes(bytes);

        StringBuilder sb = new StringBuilder();

        for (byte b : bytes) {
            sb.append(String.format("%02x", b));
        }

        return sb.toString();
    }

    // Ejecuta un SELECT COUNT(*) con un parametro entero opcional
    public static int contar(Connection cn, String sql, Integer parametro)
            throws SQLException {

        try (PreparedStatement ps = cn.prepareStatement(sql)) {

            if (parametro != null) {
                ps.setInt(1, parametro);
            }

            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public static String mensajeOk(String codigo) {
        if (codigo == null) {
            return null;
        }

        switch (codigo) {
            case "creado":
                return "El registro se guardó correctamente.";
            case "actualizado":
                return "Los cambios se guardaron correctamente.";
            case "eliminado":
                return "El registro se eliminó correctamente.";
            case "cancelada":
                return "La cita fue cancelada.";
            case "atendida":
                return "La cita quedó marcada como atendida.";
            default:
                return null;
        }
    }
}
