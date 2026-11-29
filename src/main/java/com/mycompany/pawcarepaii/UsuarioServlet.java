package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.util.Set;

@WebServlet("/UsuarioServlet")
public class UsuarioServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        if (!Acceso.exigirRol(request, response, Acceso.ADMIN)) {
            return;
        }

        request.setCharacterEncoding("UTF-8");

        String accion = Util.limpiar(request.getParameter("accion"));
        int id = Util.aEntero(request.getParameter("idUsuario"), 0);

        int propio = Util.aEntero(String.valueOf(
                request.getSession().getAttribute("idUsuario")), 0);

        if (id <= 0) {
            error(request, response, "No se encontró el usuario.");
            return;
        }

        try (Connection cn = ConexionDB.getConexion()) {

            switch (accion) {

                case "rol":
                    String rol = Util.limpiar(request.getParameter("rol"));

                    if (!Set.of(Acceso.ADMIN, Acceso.VETERINARIO,
                            Acceso.RECEPCION).contains(rol)) {
                        error(request, response, "El rol no es válido.");
                        return;
                    }

                    if (id == propio) {
                        error(request, response,
                                "No puedes cambiar tu propio rol.");
                        return;
                    }

                    actualizar(cn, "UPDATE Usuarios SET Rol = ? "
                            + "WHERE IdUsuario = ?", rol, id);
                    break;

                case "estado":
                    String estado = Util.limpiar(
                            request.getParameter("estado"));

                    if (id == propio) {
                        error(request, response,
                                "No puedes desactivar tu propia cuenta.");
                        return;
                    }

                    actualizar(cn, "UPDATE Usuarios SET Estado = ? "
                            + "WHERE IdUsuario = ?",
                            estado.equals("1") ? "1" : "0", id);
                    break;

                case "enlace":
                    if (Util.contar(cn, "SELECT COUNT(*) FROM Usuarios "
                            + "WHERE IdUsuario = ? AND Estado = 1",
                            id) == 0) {
                        error(request, response,
                                "Solo se pueden generar enlaces "
                                + "para cuentas activas.");
                        return;
                    }

                    request.setAttribute("enlace",
                            RecuperacionClave.generarEnlace(
                                    cn, request, id));

                    request.getRequestDispatcher("/usuarios.jsp")
                           .forward(request, response);
                    return;

                default:
                    error(request, response, "Acción no reconocida.");
                    return;
            }

            response.sendRedirect(request.getContextPath()
                    + "/usuarios.jsp?ok=actualizado");

        } catch (SQLException e) {

            getServletContext().log("Error al administrar usuarios", e);

            error(request, response,
                    "No se pudo completar la operación.");
        }
    }

    private void actualizar(
            Connection cn, String sql, String valor, int id)
            throws SQLException {

        try (PreparedStatement ps = cn.prepareStatement(sql)) {

            if (sql.contains("Estado")) {
                ps.setInt(1, Integer.parseInt(valor));
            } else {
                ps.setString(1, valor);
            }

            ps.setInt(2, id);
            ps.executeUpdate();
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/usuarios.jsp")
               .forward(request, response);
    }
}
