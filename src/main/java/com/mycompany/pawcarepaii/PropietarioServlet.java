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

@WebServlet("/PropietarioServlet")
public class PropietarioServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        if (!Acceso.exigirRol(request, response,
                Acceso.ADMIN, Acceso.RECEPCION)) {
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
        String dni = Util.limpiar(request.getParameter("dni"));
        String telefono = Util.limpiar(request.getParameter("telefono"));
        String correo = Util.limpiar(request.getParameter("correo"))
                .toLowerCase(Locale.ROOT);
        String direccion = Util.limpiar(request.getParameter("direccion"));

        if (edicion && id <= 0) {
            error(request, response,
                    "No se encontró el propietario que se quiere editar.");
            return;
        }

        if (nombre.isBlank() || nombre.length() > 100) {
            error(request, response,
                    "El nombre es obligatorio (máximo 100 caracteres).");
            return;
        }

        if (telefono.isBlank() || telefono.length() > 20) {
            error(request, response,
                    "El teléfono es obligatorio (máximo 20 caracteres).");
            return;
        }

        if (dni.length() > 20 || direccion.length() > 250) {
            error(request, response,
                    "El DNI o la dirección superan el largo permitido.");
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
            sql = "UPDATE Propietarios SET NombreCompleto = ?, "
                + "DNI = ?, Telefono = ?, Correo = ?, Direccion = ? "
                + "WHERE IdPropietario = ? AND Estado = 1";
        } else {
            sql = "INSERT INTO Propietarios "
                + "(NombreCompleto, DNI, Telefono, Correo, Direccion) "
                + "VALUES (?, ?, ?, ?, ?)";
        }

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, nombre);
            ps.setString(2, Util.vacioANull(dni));
            ps.setString(3, telefono);
            ps.setString(4, Util.vacioANull(correo));
            ps.setString(5, Util.vacioANull(direccion));

            if (edicion) {
                ps.setInt(6, id);
            }

            int filas = ps.executeUpdate();

            if (edicion && filas == 0) {
                error(request, response,
                        "No se encontró el propietario "
                        + "que se quiere editar.");
                return;
            }

            response.sendRedirect(request.getContextPath()
                    + "/propietarios.jsp?ok="
                    + (edicion ? "actualizado" : "creado"));

        } catch (SQLException e) {

            if (e.getErrorCode() == 2601 || e.getErrorCode() == 2627) {
                error(request, response,
                        "Ya existe un propietario con ese DNI.");
                return;
            }

            getServletContext().log("Error al guardar propietario", e);

            error(request, response,
                    "No se pudo guardar el propietario. "
                    + "Intenta nuevamente.");
        }
    }

    private void eliminar(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        int id = Util.aEntero(request.getParameter("id"), 0);

        try (Connection cn = ConexionDB.getConexion()) {

            int mascotas = Util.contar(cn,
                    "SELECT COUNT(*) FROM Mascotas "
                    + "WHERE IdPropietario = ? AND Estado = 1", id);

            if (mascotas > 0) {
                error(request, response,
                        "No se puede eliminar: el propietario "
                        + "tiene mascotas registradas.");
                return;
            }

            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE Propietarios SET Estado = 0 "
                    + "WHERE IdPropietario = ? AND Estado = 1")) {

                ps.setInt(1, id);
                ps.executeUpdate();
            }

            response.sendRedirect(request.getContextPath()
                    + "/propietarios.jsp?ok=eliminado");

        } catch (SQLException e) {

            getServletContext().log("Error al eliminar propietario", e);

            error(request, response,
                    "No se pudo eliminar el propietario.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/propietarios.jsp")
               .forward(request, response);
    }
}
