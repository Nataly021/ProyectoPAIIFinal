package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import org.mindrot.jbcrypt.BCrypt;

@WebServlet("/RestablecerServlet")
public class RestablecerServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String token = Util.limpiar(request.getParameter("token"));
        String password = request.getParameter("password");
        String confirmar = request.getParameter("confirmarPassword");

        if (token.isEmpty() || password == null || confirmar == null) {
            error(request, response,
                    "Debes completar todos los campos.");
            return;
        }

        if (!password.equals(confirmar)) {
            error(request, response,
                    "Las contraseñas no coinciden.");
            return;
        }

        int bytes = password.getBytes(StandardCharsets.UTF_8).length;

        if (password.length() < 12 || bytes > 72) {
            error(request, response,
                    "La contraseña debe tener al menos "
                    + "12 caracteres y no superar 72 bytes.");
            return;
        }

        String buscar = "SELECT IdRecuperacion, IdUsuario "
                + "FROM RecuperacionPassword "
                + "WHERE TokenHash = ? AND FechaUso IS NULL "
                + "AND FechaExpiracion > SYSDATETIME()";

        try (Connection cn = ConexionDB.getConexion()) {

            cn.setAutoCommit(false);

            try {
                int idRecuperacion;
                int idUsuario;

                try (PreparedStatement ps = cn.prepareStatement(buscar)) {
                    ps.setString(1, Util.sha256(token));

                    try (ResultSet rs = ps.executeQuery()) {

                        if (!rs.next()) {
                            cn.rollback();
                            error(request, response,
                                    "El enlace no es válido o ya venció.");
                            return;
                        }

                        idRecuperacion = rs.getInt("IdRecuperacion");
                        idUsuario = rs.getInt("IdUsuario");
                    }
                }

                String hash = BCrypt.hashpw(password, BCrypt.gensalt(12));

                try (PreparedStatement ps = cn.prepareStatement(
                        "UPDATE Usuarios SET PasswordHash = ? "
                        + "WHERE IdUsuario = ?")) {
                    ps.setString(1, hash);
                    ps.setInt(2, idUsuario);
                    ps.executeUpdate();
                }

                try (PreparedStatement ps = cn.prepareStatement(
                        "UPDATE RecuperacionPassword "
                        + "SET FechaUso = SYSDATETIME() "
                        + "WHERE IdRecuperacion = ?")) {
                    ps.setInt(1, idRecuperacion);
                    ps.executeUpdate();
                }

                cn.commit();

            } catch (SQLException e) {
                cn.rollback();
                throw e;
            }

            response.sendRedirect(request.getContextPath()
                    + "/login.jsp?clave=restablecida");

        } catch (SQLException e) {

            getServletContext().log(
                    "Error al restablecer la contrasena", e);

            error(request, response,
                    "No se pudo actualizar la contraseña. "
                    + "Intenta nuevamente.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/restablecer.jsp")
                .forward(request, response);
    }
}
