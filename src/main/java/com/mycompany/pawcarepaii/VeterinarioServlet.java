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
import java.util.Locale;

@WebServlet("/VeterinarioServlet")
public class VeterinarioServlet extends HttpServlet {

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

        if (accion.equals("eliminar")) {
            eliminar(request, response);
        } else {
            guardar(request, response, accion.equals("editar"));
        }
    }

    private void guardar(
            HttpServletRequest request,
            HttpServletResponse response,
            boolean edicion)
            throws ServletException, IOException {

        int id = Util.aEntero(request.getParameter("id"), 0);

        String nombre = Util.limpiar(request.getParameter("nombre"));
        String especialidad = Util.limpiar(
                request.getParameter("especialidad"));
        String colegiado = Util.limpiar(request.getParameter("colegiado"));
        String telefono = Util.limpiar(request.getParameter("telefono"));
        String correo = Util.limpiar(request.getParameter("correo"))
                .toLowerCase(Locale.ROOT);

        if (edicion && id <= 0) {
            error(request, response,
                    "No se encontró el veterinario que se quiere editar.");
            return;
        }

        if (nombre.isBlank() || nombre.length() > 100) {
            error(request, response,
                    "El nombre es obligatorio (máximo 100 caracteres).");
            return;
        }

        if (especialidad.length() > 100 || colegiado.length() > 30
                || telefono.length() > 20) {
            error(request, response,
                    "Alguno de los campos supera el largo permitido.");
            return;
        }

        if (!correo.isEmpty()
                && (correo.length() > 150 || !Util.correoValido(correo))) {
            error(request, response,
                    "El correo electrónico no es válido.");
            return;
        }

        String sql;

        if (edicion) {
            sql = "UPDATE Veterinarios SET NombreCompleto = ?, "
                + "Especialidad = ?, NumeroColegiado = ?, "
                + "Telefono = ?, Correo = ? "
                + "WHERE IdVeterinario = ? AND Estado = 1";
        } else {
            sql = "INSERT INTO Veterinarios "
                + "(NombreCompleto, Especialidad, NumeroColegiado, "
                + "Telefono, Correo) VALUES (?, ?, ?, ?, ?)";
        }

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, nombre);
            ps.setString(2, Util.vacioANull(especialidad));
            ps.setString(3, Util.vacioANull(colegiado));
            ps.setString(4, Util.vacioANull(telefono));
            ps.setString(5, Util.vacioANull(correo));

            if (edicion) {
                ps.setInt(6, id);
            }

            int filas = ps.executeUpdate();

            if (edicion && filas == 0) {
                error(request, response,
                        "No se encontró el veterinario "
                        + "que se quiere editar.");
                return;
            }

            response.sendRedirect(request.getContextPath()
                    + "/veterinarios.jsp?ok="
                    + (edicion ? "actualizado" : "creado"));

        } catch (SQLException e) {

            getServletContext().log("Error al guardar veterinario", e);

            error(request, response,
                    "No se pudo guardar el veterinario. "
                    + "Intenta nuevamente.");
        }
    }

    private void eliminar(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        int id = Util.aEntero(request.getParameter("id"), 0);

        try (Connection cn = ConexionDB.getConexion()) {

            int citas = Util.contar(cn,
                    "SELECT COUNT(*) FROM Citas "
                    + "WHERE IdVeterinario = ? AND Estado = 'Programada'",
                    id);

            if (citas > 0) {
                error(request, response,
                        "No se puede eliminar: el veterinario "
                        + "tiene citas programadas.");
                return;
            }

            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE Veterinarios SET Estado = 0 "
                    + "WHERE IdVeterinario = ? AND Estado = 1")) {

                ps.setInt(1, id);
                ps.executeUpdate();
            }

            response.sendRedirect(request.getContextPath()
                    + "/veterinarios.jsp?ok=eliminado");

        } catch (SQLException e) {

            getServletContext().log("Error al eliminar veterinario", e);

            error(request, response,
                    "No se pudo eliminar el veterinario.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/veterinarios.jsp")
               .forward(request, response);
    }
}
