<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%
    if (!Acceso.exigirSesion(request, response)) {
        return;
    }

    String paginaActiva = "inicio";
    String tituloPagina = "PAWCARE";
    String subtituloPagina = "Cuidamos a quienes te hacen feliz";

    int totalMascotas = 0;
    int mascotasEsteMes = 0;
    int citasHoy = 0;
    int vacunasPendientes = 0;
    boolean cargaFallida = false;

    List<String[]> proximasCitas = new ArrayList<>();

    String accesoDenegado = "denegado".equals(request.getParameter("acceso"))
            ? "No tienes permiso para entrar a esa sección." : null;

    String sqlProximas =
            "SELECT TOP 5 c.FechaHora, m.Nombre, v.NombreCompleto, c.Motivo "
            + "FROM Citas c "
            + "INNER JOIN Mascotas m ON m.IdMascota = c.IdMascota "
            + "INNER JOIN Veterinarios v ON v.IdVeterinario = c.IdVeterinario "
            + "WHERE c.Estado = 'Programada' AND c.FechaHora >= SYSDATETIME() "
            + "ORDER BY c.FechaHora";

    try (Connection cn = ConexionDB.getConexion()) {

        totalMascotas = Util.contar(cn,
                "SELECT COUNT(*) FROM Mascotas WHERE Estado = 1", null);

        mascotasEsteMes = Util.contar(cn,
                "SELECT COUNT(*) FROM Mascotas WHERE Estado = 1 "
                + "AND MONTH(FechaRegistro) = MONTH(GETDATE()) "
                + "AND YEAR(FechaRegistro) = YEAR(GETDATE())", null);

        citasHoy = Util.contar(cn,
                "SELECT COUNT(*) FROM Citas WHERE Estado = 'Programada' "
                + "AND CAST(FechaHora AS DATE) = CAST(GETDATE() AS DATE)",
                null);

        vacunasPendientes = Util.contar(cn,
                "SELECT COUNT(*) FROM Vacunaciones x "
                + "WHERE x.ProximaDosis IS NOT NULL "
                + "AND x.ProximaDosis >= CAST(GETDATE() AS DATE) "
                + "AND NOT EXISTS (SELECT 1 FROM Vacunaciones y "
                + "WHERE y.IdMascota = x.IdMascota "
                + "AND y.Vacuna = x.Vacuna "
                + "AND y.FechaAplicacion > x.FechaAplicacion)", null);

        try (PreparedStatement ps = cn.prepareStatement(sqlProximas);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                proximasCitas.add(new String[] {
                    Util.fechaHora(rs.getTimestamp("FechaHora")),
                    rs.getString("Nombre"),
                    rs.getString("NombreCompleto"),
                    rs.getString("Motivo")
                });
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar el panel de inicio", e);
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Inicio</title>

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

        <% if (accesoDenegado != null) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                <%= accesoDenegado %>
            </div>
        <% } %>

        <% if (cargaFallida) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                No se pudieron cargar los datos del panel.
            </div>
        <% } %>

        <section class="tarjetas">

            <div class="tarjeta">
                <i class="fa-solid fa-paw"></i>
                <h3>Mascotas registradas</h3>
                <div class="numero"><%= totalMascotas %></div>
                <div class="detalle">
                    <%= mascotasEsteMes %> nuevas este mes
                </div>
            </div>

            <div class="tarjeta">
                <i class="fa-solid fa-calendar-check"></i>
                <h3>Citas de hoy</h3>
                <div class="numero"><%= citasHoy %></div>
                <div class="detalle">Programadas para hoy</div>
            </div>

            <div class="tarjeta">
                <i class="fa-solid fa-syringe"></i>
                <h3>Vacunación</h3>
                <div class="numero"><%= vacunasPendientes %></div>
                <div class="detalle">Próximas dosis pendientes</div>
            </div>

        </section>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Próximas citas</h2>
                    <p>Las cinco siguientes en la agenda</p>
                </div>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-datos">
                    <thead>
                        <tr>
                            <th>Fecha y hora</th>
                            <th>Mascota</th>
                            <th>Veterinario</th>
                            <th>Motivo</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (proximasCitas.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="4" class="sin-registros">
                                <i class="fa-solid fa-calendar-xmark"></i>
                                No hay citas programadas.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] c : proximasCitas) { %>
                        <tr>
                            <td><strong><%= Util.esc(c[0]) %></strong></td>
                            <td><%= Util.esc(c[1]) %></td>
                            <td><%= Util.esc(c[2]) %></td>
                            <td><%= Util.esc(c[3]) %></td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

        <section class="bienvenida">
            <h2>Bienvenido a PawCare</h2>
            <p>
                Gestiona mascotas, propietarios, citas y el historial
                clínico desde un solo lugar.
            </p>
        </section>

    </main>

</div>

</body>
</html>
