package com.mycompany.pawcarepaii;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.Set;

@WebServlet("/MascotaServlet")
public class MascotaServlet extends HttpServlet {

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
        int idPropietario = Util.aEntero(
                request.getParameter("idPropietario"), 0);

        String nombre = Util.limpiar(request.getParameter("nombre"));
        String especie = Util.limpiar(request.getParameter("especie"));
        String raza = Util.limpiar(request.getParameter("raza"));
        String sexo = Util.limpiar(request.getParameter("sexo"));
        String fecha = Util.limpiar(
                request.getParameter("fechaNacimiento"));
        String color = Util.limpiar(request.getParameter("color"));
        String pesoTexto = Util.limpiar(request.getParameter("peso"));
        String propietario = Util.limpiar(
                request.getParameter("propietario"));
        String telefono = Util.limpiar(request.getParameter("telefono"));
        String observaciones = Util.limpiar(
                request.getParameter("observaciones"));

        if (edicion && id <= 0) {
            error(request, response,
                    "No se encontró la mascota que se quiere editar.");
            return;
        }

        if (nombre.isBlank() || nombre.length() > 100) {
            error(request, response,
                    "El nombre es obligatorio y no puede pasar "
                    + "de 100 caracteres.");
            return;
        }

        if (!Set.of("Perro", "Gato", "Conejo", "Ave", "Otro")
                .contains(especie)) {
            error(request, response, "Selecciona una especie válida.");
            return;
        }

        if (!Set.of("Macho", "Hembra").contains(sexo)) {
            error(request, response, "Selecciona el sexo de la mascota.");
            return;
        }

        if (idPropietario == 0
                && (propietario.isBlank() || propietario.length() > 100)) {
            error(request, response,
                    "Indica el nombre del propietario "
                    + "(máximo 100 caracteres).");
            return;
        }

        if (raza.length() > 100 || color.length() > 50
                || telefono.length() > 20
                || observaciones.length() > 500) {
            error(request, response,
                    "Alguno de los campos supera el largo permitido.");
            return;
        }

        Date fechaNacimiento = null;
        BigDecimal peso = null;

        try {
            if (!fecha.isBlank()) {
                LocalDate nacimiento = LocalDate.parse(fecha);

                if (nacimiento.isAfter(LocalDate.now())) {
                    error(request, response,
                            "La fecha de nacimiento no puede ser futura.");
                    return;
                }

                fechaNacimiento = Date.valueOf(nacimiento);
            }

            if (!pesoTexto.isBlank()) {
                peso = new BigDecimal(pesoTexto);

                if (peso.signum() <= 0 || peso.compareTo(
                        new BigDecimal("999999.99")) > 0) {
                    error(request, response,
                            "El peso debe ser mayor que cero.");
                    return;
                }
            }

        } catch (DateTimeParseException | NumberFormatException e) {
            error(request, response,
                    "La fecha o el peso tienen un formato inválido.");
            return;
        }

        String sql;

        if (edicion) {
            sql = "UPDATE Mascotas SET Nombre = ?, Especie = ?, "
                + "Raza = ?, Sexo = ?, FechaNacimiento = ?, "
                + "Color = ?, Peso = ?, NombrePropietario = ?, "
                + "TelefonoPropietario = ?, Observaciones = ?, "
                + "IdPropietario = ? "
                + "WHERE IdMascota = ? AND Estado = 1";
        } else {
            sql = "INSERT INTO Mascotas "
                + "(Nombre, Especie, Raza, Sexo, "
                + "FechaNacimiento, Color, Peso, "
                + "NombrePropietario, TelefonoPropietario, "
                + "Observaciones, IdPropietario) "
                + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";
        }

        try (Connection cn = ConexionDB.getConexion()) {

            if (idPropietario > 0) {
                String[] datos = datosPropietario(cn, idPropietario);

                if (datos == null) {
                    error(request, response,
                            "El propietario seleccionado ya no "
                            + "está disponible.");
                    return;
                }

                propietario = datos[0];
                telefono = datos[1];
            }

            try (PreparedStatement ps = cn.prepareStatement(sql)) {

                ps.setString(1, nombre);
                ps.setString(2, especie);
                ps.setString(3, Util.vacioANull(raza));
                ps.setString(4, sexo);

                if (fechaNacimiento == null) {
                    ps.setNull(5, Types.DATE);
                } else {
                    ps.setDate(5, fechaNacimiento);
                }

                ps.setString(6, Util.vacioANull(color));

                if (peso == null) {
                    ps.setNull(7, Types.DECIMAL);
                } else {
                    ps.setBigDecimal(7, peso);
                }

                ps.setString(8, propietario);
                ps.setString(9, Util.vacioANull(telefono));
                ps.setString(10, Util.vacioANull(observaciones));

                if (idPropietario > 0) {
                    ps.setInt(11, idPropietario);
                } else {
                    ps.setNull(11, Types.INTEGER);
                }

                if (edicion) {
                    ps.setInt(12, id);
                }

                int filas = ps.executeUpdate();

                if (edicion && filas == 0) {
                    error(request, response,
                            "No se encontró la mascota que "
                            + "se quiere editar.");
                    return;
                }
            }

            response.sendRedirect(request.getContextPath()
                    + "/mascotas.jsp?ok="
                    + (edicion ? "actualizado" : "creado"));

        } catch (SQLException e) {

            getServletContext().log("Error al guardar mascota", e);

            error(request, response,
                    "No se pudo guardar la mascota. "
                    + "Intenta nuevamente.");
        }
    }

    private void eliminar(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        if (!Acceso.exigirRol(request, response,
                Acceso.ADMIN, Acceso.RECEPCION)) {
            return;
        }

        int id = Util.aEntero(request.getParameter("id"), 0);

        try (Connection cn = ConexionDB.getConexion()) {

            int citas = Util.contar(cn,
                    "SELECT COUNT(*) FROM Citas "
                    + "WHERE IdMascota = ? AND Estado = 'Programada'",
                    id);

            if (citas > 0) {
                error(request, response,
                        "La mascota tiene citas programadas. "
                        + "Cancélalas antes de eliminarla.");
                return;
            }

            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE Mascotas SET Estado = 0 "
                    + "WHERE IdMascota = ? AND Estado = 1")) {

                ps.setInt(1, id);
                ps.executeUpdate();
            }

            response.sendRedirect(request.getContextPath()
                    + "/mascotas.jsp?ok=eliminado");

        } catch (SQLException e) {

            getServletContext().log("Error al eliminar mascota", e);

            error(request, response,
                    "No se pudo eliminar la mascota.");
        }
    }

    private String[] datosPropietario(Connection cn, int idPropietario)
            throws SQLException {

        String sql = "SELECT NombreCompleto, Telefono "
                + "FROM Propietarios "
                + "WHERE IdPropietario = ? AND Estado = 1";

        try (PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setInt(1, idPropietario);

            try (ResultSet rs = ps.executeQuery()) {

                if (!rs.next()) {
                    return null;
                }

                String telefono = rs.getString("Telefono");

                return new String[] {
                    rs.getString("NombreCompleto"),
                    telefono == null ? "" : telefono
                };
            }
        }
    }

    private void error(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/mascotas.jsp")
               .forward(request, response);
    }
}
