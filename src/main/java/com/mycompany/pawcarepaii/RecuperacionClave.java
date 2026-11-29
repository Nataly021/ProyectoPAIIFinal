package com.mycompany.pawcarepaii;

import jakarta.servlet.http.HttpServletRequest;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;

public final class RecuperacionClave {

    private RecuperacionClave() {
    }

    // Crea un token nuevo (vigente 30 minutos) y devuelve el enlace
    public static String generarEnlace(
            Connection cn,
            HttpServletRequest request,
            int idUsuario) throws SQLException {

        String token = Util.tokenAleatorio();

        String anular =
                "UPDATE RecuperacionPassword "
                + "SET FechaExpiracion = SYSDATETIME() "
                + "WHERE IdUsuario = ? AND FechaUso IS NULL "
                + "AND FechaExpiracion > SYSDATETIME()";

        try (PreparedStatement ps = cn.prepareStatement(anular)) {
            ps.setInt(1, idUsuario);
            ps.executeUpdate();
        }

        String insertar =
                "INSERT INTO RecuperacionPassword "
                + "(IdUsuario, TokenHash, FechaExpiracion) "
                + "VALUES (?, ?, DATEADD(MINUTE, 30, SYSDATETIME()))";

        try (PreparedStatement ps = cn.prepareStatement(insertar)) {
            ps.setInt(1, idUsuario);
            ps.setString(2, Util.sha256(token));
            ps.executeUpdate();
        }

        return request.getScheme() + "://"
                + request.getServerName() + ":"
                + request.getServerPort()
                + request.getContextPath()
                + "/restablecer.jsp?token=" + token;
    }
}
