package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Types;

@WebServlet("/HistorialServlet")
public class HistorialServlet extends HttpServlet {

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

        String motivo = Util.limpiar(request.getParameter("motivo"));
        String diagnostico = Util.limpiar(
                request.getParameter("diagnostico"));
        String tratamiento = Util.limpiar(
                request.getParameter("tratamiento"));
        String pesoTexto = Util.limpiar(request.getParameter("peso"));
        String observaciones = Util.limpiar(
                request.getParameter("observaciones"));

        if (idMascota <= 0 || idVeterinario <= 0) {
            error(request, response,
                    "Selecciona la mascota y el veterinario.");
            return;
        }

        if (motivo.isBlank() || motivo.length() > 250
                || diagnostico.isBlank() || diagnostico.length() > 500) {
            error(request, response,
                    "El motivo y el diagnóstico son obligatorios "
                    + "(máximo 250 y 500 caracteres).");
            return;
        }

        if (tratamiento.length() > 500 || observaciones.length() > 500) {
            error(request, response,
                    "El tratamiento y las observaciones no pueden "
                    + "pasar de 500 caracteres.");
            return;
        }

        BigDecimal peso = null;

        try {
            if (!pesoTexto.isBlank()) {
                peso = new BigDecimal(pesoTexto);

                if (peso.signum() <= 0 || peso.compareTo(
                        new BigDecimal("999999.99")) > 0) {
                    error(request, response,
                            "El peso debe ser mayor que cero.");
                    return;
                }
            }
        } catch (NumberFormatException e) {
            error(request, response, "El peso no es válido.");
            return;
        }

        String insertar = "INSERT INTO HistorialClinico "
                + "(IdMascota, IdVeterinario, Motivo, Diagnostico, "
                + "Tratamiento, PesoRegistrado, Observaciones) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection cn = ConexionDB.getConexion()) {

            cn.setAutoCommit(false);

            try {
                if (Util.contar(cn, "SELECT COUNT(*) FROM Mascotas "
                        + "WHERE IdMascota = ? AND Estado = 1",
                        idMascota) == 0
                    || Util.contar(cn, "SELECT COUNT(*) FROM Veterinarios "
                        + "WHERE IdVeterinario = ? AND Estado = 1",
                        idVeterinario) == 0) {

                    cn.rollback();
                    error(request, response,
                            "La mascota o el veterinario "
                            + "ya no están disponibles.");
                    return;
                }

                try (PreparedStatement ps = cn.prepareStatement(insertar)) {

                    ps.setInt(1, idMascota);
                    ps.setInt(2, idVeterinario);
                    ps.setString(3, motivo);
                    ps.setString(4, diagnostico);
                    ps.setString(5, Util.vacioANull(tratamiento));

                    if (peso == null) {
                        ps.setNull(6, Types.DECIMAL);
                    } else {
                        ps.setBigDecimal(6, peso);
                    }

                    ps.setString(7, Util.vacioANull(observaciones));
                    ps.executeUpdate();
                }

                // El peso de la consulta pasa a ser el peso actual
                if (peso != null) {
                    try (PreparedStatement ps = cn.prepareStatement(
                            "UPDATE Mascotas SET Peso = ? "
                            + "WHERE IdMascota = ?")) {

                        ps.setBigDecimal(1, peso);
                        ps.setInt(2, idMascota);
                        ps.executeUpdate();
                    }
                }

                cn.commit();

            } catch (SQLException e) {
                cn.rollback();
                throw e;
            }

            response.sendRedirect(request.getContextPath()
                    + "/historial.jsp?mascota=" + idMascota
                    + "&ok=creado");

        } catch (SQLException e) {

            getServletContext().log("Error al guardar historial", e);

            error(request, response,
                    "No se pudo guardar la nota clínica. "
                    + "Intenta nuevamente.");
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/historial.jsp")
               .forward(request, response);
    }
}
