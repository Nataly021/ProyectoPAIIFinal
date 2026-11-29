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
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;

@WebServlet("/CitaServlet")
public class CitaServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        if (!Acceso.exigirSesion(request, response)) {
            return;
        }

        request.setCharacterEncoding("UTF-8");

        String accion = Util.limpiar(request.getParameter("accion"));

        switch (accion) {
            case "cancelar":
                if (Acceso.exigirRol(request, response,
                        Acceso.ADMIN, Acceso.RECEPCION)) {
                    cambiarEstado(request, response,
                            "Cancelada", "cancelada");
                }
                break;

            case "atender":
                if (Acceso.exigirRol(request, response,
                        Acceso.ADMIN, Acceso.VETERINARIO)) {
                    cambiarEstado(request, response,
                            "Atendida", "atendida");
                }
                break;

            case "guardar":
            case "editar":
                if (Acceso.exigirRol(request, response,
                        Acceso.ADMIN, Acceso.RECEPCION)) {
                    guardar(request, response, accion.equals("editar"));
                }
                break;

            default:
                response.sendRedirect(
                        request.getContextPath() + "/citas.jsp");
        }
    }

    private void guardar(
            HttpServletRequest request,
            HttpServletResponse response,
            boolean edicion)
            throws ServletException, IOException {

        int id = Util.aEntero(request.getParameter("id"), 0);
        int idMascota = Util.aEntero(request.getParameter("idMascota"), 0);
        int idVeterinario = Util.aEntero(
                request.getParameter("idVeterinario"), 0);

        String fechaTexto = Util.limpiar(request.getParameter("fechaHora"));
        String motivo = Util.limpiar(request.getParameter("motivo"));
        String observaciones = Util.limpiar(
                request.getParameter("observaciones"));

        if (edicion && id <= 0) {
            error(request, response,
                    "No se encontró la cita que se quiere reprogramar.");
            return;
        }

        if (idMascota <= 0 || idVeterinario <= 0) {
            error(request, response,
                    "Selecciona la mascota y el veterinario.");
            return;
        }

        if (motivo.isBlank() || motivo.length() > 250
                || observaciones.length() > 500) {
            error(request, response,
                    "El motivo es obligatorio (máximo 250 caracteres) "
                    + "y las observaciones no pueden pasar de 500.");
            return;
        }

        LocalDateTime fechaHora;

        try {
            fechaHora = LocalDateTime.parse(fechaTexto);
        } catch (DateTimeParseException e) {
            error(request, response, "La fecha y la hora no son válidas.");
            return;
        }

        if (!fechaHora.isAfter(LocalDateTime.now())) {
            error(request, response,
                    "La cita debe programarse para una fecha futura.");
            return;
        }

        Timestamp marca = Timestamp.valueOf(fechaHora);

        try (Connection cn = ConexionDB.getConexion()) {

            if (Util.contar(cn, "SELECT COUNT(*) FROM Mascotas "
                    + "WHERE IdMascota = ? AND Estado = 1",
                    idMascota) == 0) {
                error(request, response,
                        "La mascota seleccionada no está disponible.");
                return;
            }

            if (Util.contar(cn, "SELECT COUNT(*) FROM Veterinarios "
                    + "WHERE IdVeterinario = ? AND Estado = 1",
                    idVeterinario) == 0) {
                error(request, response,
                        "El veterinario seleccionado no está disponible.");
                return;
            }

            if (hayChoque(cn, idVeterinario, id, marca)) {
                error(request, response,
                        "El veterinario ya tiene una cita en ese "
                        + "horario. Deja al menos 30 minutos entre citas.");
                return;
            }

            String sql;

            if (edicion) {
                sql = "UPDATE Citas SET IdMascota = ?, "
                    + "IdVeterinario = ?, FechaHora = ?, "
                    + "Motivo = ?, Observaciones = ? "
                    + "WHERE IdCita = ? AND Estado = 'Programada'";
            } else {
                sql = "INSERT INTO Citas "
                    + "(IdMascota, IdVeterinario, FechaHora, "
                    + "Motivo, Observaciones) VALUES (?, ?, ?, ?, ?)";
            }

            try (PreparedStatement ps = cn.prepareStatement(sql)) {

                ps.setInt(1, idMascota);
                ps.setInt(2, idVeterinario);
                ps.setTimestamp(3, marca);
                ps.setString(4, motivo);
                ps.setString(5, Util.vacioANull(observaciones));

                if (edicion) {
                    ps.setInt(6, id);
                }

                int filas = ps.executeUpdate();

                if (edicion && filas == 0) {
                    error(request, response,
                            "Solo se pueden reprogramar citas "
                            + "que sigan programadas.");
                    return;
                }
            }

            response.sendRedirect(request.getContextPath()
                    + "/citas.jsp?ok="
                    + (edicion ? "actualizado" : "creado"));

        } catch (SQLException e) {

            if (e.getErrorCode() == 2601 || e.getErrorCode() == 2627) {
                error(request, response,
                        "El veterinario ya tiene una cita a esa hora.");
                return;
            }

            getServletContext().log("Error al guardar cita", e);

            error(request, response,
                    "No se pudo guardar la cita. Intenta nuevamente.");
        }
    }

    // Busca citas programadas del mismo veterinario a menos de 30 minutos
    private boolean hayChoque(
            Connection cn, int idVeterinario, int idCita, Timestamp marca)
            throws SQLException {

        String sql = "SELECT COUNT(*) FROM Citas "
                + "WHERE IdVeterinario = ? AND Estado = 'Programada' "
                + "AND IdCita <> ? "
                + "AND ABS(DATEDIFF(MINUTE, FechaHora, ?)) < 30";

        try (PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setInt(1, idVeterinario);
            ps.setInt(2, idCita);
            ps.setTimestamp(3, marca);

            try (java.sql.ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getInt(1) > 0;
            }
        }
    }

    private void cambiarEstado(
            HttpServletRequest request,
            HttpServletResponse response,
            String estado,
            String codigo)
            throws ServletException, IOException {

        int id = Util.aEntero(request.getParameter("id"), 0);

        String sql = "UPDATE Citas SET Estado = ? "
                + "WHERE IdCita = ? AND Estado = 'Programada'";

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, estado);
            ps.setInt(2, id);

            if (ps.executeUpdate() == 0) {
                error(request, response,
                        "La cita ya no está programada.");
                return;
            }

            response.sendRedirect(request.getContextPath()
                    + "/citas.jsp?ok=" + codigo);

        } catch (SQLException e) {

            getServletContext().log("Error al cambiar estado de cita", e);

            error(request, response,
                    "No se pudo actualizar la cita.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/citas.jsp")
               .forward(request, response);
    }
}
