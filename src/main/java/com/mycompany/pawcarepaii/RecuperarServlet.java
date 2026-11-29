package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Locale;

@WebServlet("/RecuperarServlet")
public class RecuperarServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String correo = Util.limpiar(request.getParameter("correo"))
                .toLowerCase(Locale.ROOT);

        if (correo.isEmpty() || correo.length() > 150
                || !Util.correoValido(correo)) {

            mostrar(request, response, "error",
                    "Escribe un correo electrónico válido.");
            return;
        }

        String sql = "SELECT IdUsuario FROM Usuarios "
                + "WHERE Correo = ? AND Estado = 1";

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, correo);

            try (ResultSet rs = ps.executeQuery()) {

                if (rs.next()) {
                    String enlace = RecuperacionClave.generarEnlace(
                            cn, request, rs.getInt("IdUsuario"));

                    getServletContext().log(
                            "Enlace de recuperacion para "
                            + correo + ": " + enlace);
                }
            }

        } catch (SQLException e) {

            getServletContext().log(
                    "Error al solicitar recuperacion", e);

            mostrar(request, response, "error",
                    "No se pudo procesar la solicitud. "
                    + "Intenta nuevamente.");
            return;
        }

        mostrar(request, response, "exito",
                "Si el correo está registrado, se generó un enlace "
                + "de recuperación válido por 30 minutos. "
                + "Solicítalo al administrador del sistema.");
    }

    private void mostrar(
            HttpServletRequest request,
            HttpServletResponse response,
            String tipo,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute(tipo, mensaje);

        request.getRequestDispatcher("/recuperar.jsp")
                .forward(request, response);
    }
}
