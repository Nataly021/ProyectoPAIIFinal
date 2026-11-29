<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.time.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%
    if (!Acceso.exigirSesion(request, response)) {
        return;
    }

    String paginaActiva = "mascotas";
    String tituloPagina = "FICHA DE MASCOTA";
    String subtituloPagina = "Datos, citas, historial y vacunas";

    int id = Util.aEntero(request.getParameter("id"), 0);

    boolean puedeAgendar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.RECEPCION);
    boolean puedeAtender =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.VETERINARIO);

    String[] ficha = null;
    String edad = "-";

    List<String[]> citas = new ArrayList<>();
    List<String[]> historial = new ArrayList<>();
    List<String[]> vacunas = new ArrayList<>();

    try (Connection cn = ConexionDB.getConexion()) {

        String sqlFicha =
                "SELECT Nombre, Especie, Raza, Sexo, FechaNacimiento, "
                + "Color, Peso, NombrePropietario, TelefonoPropietario, "
                + "Observaciones, FechaRegistro "
                + "FROM Mascotas WHERE IdMascota = ? AND Estado = 1";

        try (PreparedStatement ps = cn.prepareStatement(sqlFicha)) {
            ps.setInt(1, id);

            try (ResultSet rs = ps.executeQuery()) {

                if (!rs.next()) {
                    response.sendRedirect(request.getContextPath()
                            + "/mascotas.jsp");
                    return;
                }

                java.sql.Date nac = rs.getDate("FechaNacimiento");
                java.math.BigDecimal peso = rs.getBigDecimal("Peso");

                if (nac != null) {
                    Period p = Period.between(
                            nac.toLocalDate(), LocalDate.now());
                    edad = p.getYears() + " años, " + p.getMonths() + " meses";
                }

                ficha = new String[] {
                    rs.getString("Nombre"),
                    rs.getString("Especie"),
                    rs.getString("Raza"),
                    rs.getString("Sexo"),
                    Util.fecha(nac),
                    rs.getString("Color"),
                    peso == null ? null : peso.toPlainString() + " kg",
                    rs.getString("NombrePropietario"),
                    rs.getString("TelefonoPropietario"),
                    rs.getString("Observaciones"),
                    Util.fecha(new java.sql.Date(
                            rs.getTimestamp("FechaRegistro").getTime()))
                };
            }
        }

        String sqlCitas =
                "SELECT c.FechaHora, v.NombreCompleto, c.Motivo, c.Estado "
                + "FROM Citas c INNER JOIN Veterinarios v "
                + "ON v.IdVeterinario = c.IdVeterinario "
                + "WHERE c.IdMascota = ? ORDER BY c.FechaHora DESC";

        try (PreparedStatement ps = cn.prepareStatement(sqlCitas)) {
            ps.setInt(1, id);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    citas.add(new String[] {
                        Util.fechaHora(rs.getTimestamp("FechaHora")),
                        rs.getString("NombreCompleto"),
                        rs.getString("Motivo"),
                        rs.getString("Estado")
                    });
                }
            }
        }

        String sqlHistorial =
                "SELECT h.FechaConsulta, v.NombreCompleto, h.Motivo, "
                + "h.Diagnostico, h.Tratamiento "
                + "FROM HistorialClinico h INNER JOIN Veterinarios v "
                + "ON v.IdVeterinario = h.IdVeterinario "
                + "WHERE h.IdMascota = ? ORDER BY h.FechaConsulta DESC";

        try (PreparedStatement ps = cn.prepareStatement(sqlHistorial)) {
            ps.setInt(1, id);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    historial.add(new String[] {
                        Util.fechaHora(rs.getTimestamp("FechaConsulta")),
                        rs.getString("NombreCompleto"),
                        rs.getString("Motivo"),
                        rs.getString("Diagnostico"),
                        rs.getString("Tratamiento")
                    });
                }
            }
        }

        String sqlVacunas =
                "SELECT x.Vacuna, x.FechaAplicacion, x.ProximaDosis, "
                + "v.NombreCompleto "
                + "FROM Vacunaciones x INNER JOIN Veterinarios v "
                + "ON v.IdVeterinario = x.IdVeterinario "
                + "WHERE x.IdMascota = ? ORDER BY x.FechaAplicacion DESC";

        try (PreparedStatement ps = cn.prepareStatement(sqlVacunas)) {
            ps.setInt(1, id);

            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    vacunas.add(new String[] {
                        rs.getString("Vacuna"),
                        Util.fecha(rs.getDate("FechaAplicacion")),
                        Util.fecha(rs.getDate("ProximaDosis")),
                        rs.getString("NombreCompleto")
                    });
                }
            }
        }

    } catch (SQLException e) {
        application.log("Error al cargar la ficha de la mascota", e);
        response.sendRedirect(request.getContextPath() + "/mascotas.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Ficha de mascota</title>

    <link rel="stylesheet"
          href="${pageContext.request.contextPath}/css/estilos.css">

    <link rel="stylesheet"
          href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
</head>

<body>

<div class="contenedor">

    <%@ include file="/WEB-INF/jspf/menu.jspf" %>

    <main class="principal">

        <%@ include file="/WEB-INF/jspf/banner.jspf" %>

        <section class="panel-formulario">

            <h2><%= Util.esc(ficha[0]) %></h2>
            <p class="nota"><%= Util.esc(ficha[1]) %> · <%= Util.esc(ficha[3]) %></p>

            <div class="ficha">
                <div class="dato"><span>Raza</span><strong><%= Util.esc(Util.guion(ficha[2])) %></strong></div>
                <div class="dato"><span>Fecha de nacimiento</span><strong><%= Util.esc(ficha[4]) %></strong></div>
                <div class="dato"><span>Edad</span><strong><%= Util.esc(edad) %></strong></div>
                <div class="dato"><span>Color</span><strong><%= Util.esc(Util.guion(ficha[5])) %></strong></div>
                <div class="dato"><span>Peso actual</span><strong><%= Util.esc(Util.guion(ficha[6])) %></strong></div>
                <div class="dato"><span>Registrada el</span><strong><%= Util.esc(ficha[10]) %></strong></div>
                <div class="dato"><span>Propietario</span><strong><%= Util.esc(ficha[7]) %></strong></div>
                <div class="dato"><span>Teléfono</span><strong><%= Util.esc(Util.guion(ficha[8])) %></strong></div>
                <div class="dato ancho-completo"><span>Observaciones</span><strong><%= Util.esc(Util.guion(ficha[9])) %></strong></div>
            </div>

            <div class="atajos">
                <a class="btn-secundario"
                   href="${pageContext.request.contextPath}/mascotas.jsp?editar=<%= id %>">
                    <i class="fa-solid fa-pen"></i> Editar datos
                </a>

                <% if (puedeAgendar) { %>
                <a class="btn-secundario"
                   href="${pageContext.request.contextPath}/citas.jsp?mascota=<%= id %>">
                    <i class="fa-solid fa-calendar-plus"></i> Agendar cita
                </a>
                <% } %>

                <% if (puedeAtender) { %>
                <a class="btn-secundario"
                   href="${pageContext.request.contextPath}/historial.jsp?mascota=<%= id %>">
                    <i class="fa-solid fa-notes-medical"></i> Nueva nota clínica
                </a>

                <a class="btn-secundario"
                   href="${pageContext.request.contextPath}/vacunacion.jsp?mascota=<%= id %>">
                    <i class="fa-solid fa-syringe"></i> Registrar vacuna
                </a>
                <% } %>

                <a class="btn-secundario"
                   href="${pageContext.request.contextPath}/mascotas.jsp">
                    <i class="fa-solid fa-arrow-left"></i> Volver
                </a>
            </div>

        </section>

        <section class="tabla-contenedor">
            <div class="tabla-encabezado"><h2>Citas</h2></div>
            <div class="tabla-responsive">
                <table class="tabla-datos">
                    <thead>
                        <tr><th>Fecha y hora</th><th>Veterinario</th><th>Motivo</th><th>Estado</th></tr>
                    </thead>
                    <tbody>
                    <% if (citas.isEmpty()) { %>
                        <tr class="fila-vacia"><td colspan="4" class="sin-registros">Sin citas registradas.</td></tr>
                    <% } %>
                    <% for (String[] c : citas) { %>
                        <tr>
                            <td><strong><%= Util.esc(c[0]) %></strong></td>
                            <td><%= Util.esc(c[1]) %></td>
                            <td><%= Util.esc(c[2]) %></td>
                            <td><span class="estado <%= c[3].toLowerCase() %>"><%= Util.esc(c[3]) %></span></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="tabla-contenedor">
            <div class="tabla-encabezado"><h2>Historial clínico</h2></div>
            <div class="tabla-responsive">
                <table class="tabla-datos">
                    <thead>
                        <tr><th>Fecha</th><th>Veterinario</th><th>Motivo</th><th>Diagnóstico</th><th>Tratamiento</th></tr>
                    </thead>
                    <tbody>
                    <% if (historial.isEmpty()) { %>
                        <tr class="fila-vacia"><td colspan="5" class="sin-registros">Sin notas clínicas.</td></tr>
                    <% } %>
                    <% for (String[] h : historial) { %>
                        <tr>
                            <td><strong><%= Util.esc(h[0]) %></strong></td>
                            <td><%= Util.esc(h[1]) %></td>
                            <td><%= Util.esc(h[2]) %></td>
                            <td><%= Util.esc(h[3]) %></td>
                            <td><%= Util.esc(Util.guion(h[4])) %></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="tabla-contenedor">
            <div class="tabla-encabezado"><h2>Vacunas</h2></div>
            <div class="tabla-responsive">
                <table class="tabla-datos">
                    <thead>
                        <tr><th>Vacuna</th><th>Aplicada</th><th>Próxima dosis</th><th>Veterinario</th></tr>
                    </thead>
                    <tbody>
                    <% if (vacunas.isEmpty()) { %>
                        <tr class="fila-vacia"><td colspan="4" class="sin-registros">Sin vacunas registradas.</td></tr>
                    <% } %>
                    <% for (String[] v : vacunas) { %>
                        <tr>
                            <td><strong><%= Util.esc(v[0]) %></strong></td>
                            <td><%= Util.esc(v[1]) %></td>
                            <td><%= Util.esc(v[2]) %></td>
                            <td><%= Util.esc(v[3]) %></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>
        </section>

    </main>

</div>

</body>
</html>
