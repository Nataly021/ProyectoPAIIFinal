package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;

@WebServlet("/VacunacionServlet")
public class VacunacionServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        if (!Acceso.exigirRol(request, response,
                Acceso.ADMIN, Acceso.VETERINARIO)) {
            return;
        }

        request.setCharacterEncoding("UTF-8");

        int idMascota = Util.aEntero(request.getParameter("idMascota"), 0);
        int idVeterinario = Util.aEntero(
                request.getParameter("idVeterinario"), 0);

        String vacuna = Util.limpiar(request.getParameter("vacuna"));
        String lote = Util.limpiar(request.getParameter("lote"));
        String aplicacionTexto = Util.limpiar(
                request.getParameter("fechaAplicacion"));
        String proximaTexto = Util.limpiar(
                request.getParameter("proximaDosis"));
        String observaciones = Util.limpiar(
                request.getParameter("observaciones"));

        if (idMascota <= 0 || idVeterinario <= 0) {
            error(request, response,
                    "Selecciona la mascota y el veterinario.");
            return;
        }

        if (vacuna.isBlank() || vacuna.length() > 100
                || lote.length() > 50 || observaciones.length() > 300) {
            error(request, response,
                    "El nombre de la vacuna es obligatorio y los "
                    + "campos no pueden superar el largo permitido.");
            return;
        }

        LocalDate aplicacion;
        LocalDate proxima = null;

        try {
            aplicacion = LocalDate.parse(aplicacionTexto);

            if (!proximaTexto.isBlank()) {
                proxima = LocalDate.parse(proximaTexto);
            }
        } catch (DateTimeParseException e) {
            error(request, response, "Las fechas no son válidas.");
            return;
        }

        if (aplicacion.isAfter(LocalDate.now())) {
            error(request, response,
                    "La fecha de aplicación no puede ser futura.");
            return;
        }

        if (proxima != null && !proxima.isAfter(aplicacion)) {
            error(request, response,
                    "La próxima dosis debe ser posterior "
                    + "a la fecha de aplicación.");
            return;
        }

        String sql = "INSERT INTO Vacunaciones "
                + "(IdMascota, IdVeterinario, Vacuna, Lote, "
                + "FechaAplicacion, ProximaDosis, Observaciones) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection cn = ConexionDB.getConexion()) {

            if (Util.contar(cn, "SELECT COUNT(*) FROM Mascotas "
                    + "WHERE IdMascota = ? AND Estado = 1",
                    idMascota) == 0
                || Util.contar(cn, "SELECT COUNT(*) FROM Veterinarios "
                    + "WHERE IdVeterinario = ? AND Estado = 1",
                    idVeterinario) == 0) {

                error(request, response,
                        "La mascota o el veterinario "
                        + "ya no están disponibles.");
                return;
            }

            try (PreparedStatement ps = cn.prepareStatement(sql)) {

                ps.setInt(1, idMascota);
                ps.setInt(2, idVeterinario);
                ps.setString(3, vacuna);
                ps.setString(4, Util.vacioANull(lote));
                ps.setDate(5, Date.valueOf(aplicacion));

                if (proxima == null) {
                    ps.setNull(6, Types.DATE);
                } else {
                    ps.setDate(6, Date.valueOf(proxima));
                }

                ps.setString(7, Util.vacioANull(observaciones));
                ps.executeUpdate();
            }

            response.sendRedirect(request.getContextPath()
                    + "/vacunacion.jsp?mascota=" + idMascota
                    + "&ok=creado");

        } catch (SQLException e) {

            getServletContext().log("Error al guardar vacunacion", e);

            error(request, response,
                    "No se pudo guardar la vacuna. Intenta nuevamente.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/vacunacion.jsp")
               .forward(request, response);
    }
}
