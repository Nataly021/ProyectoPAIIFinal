<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%!
    private String sel(String actual, String opcion) {
        return opcion.equals(actual) ? " selected" : "";
    }
%>
<%
    if (!Acceso.exigirSesion(request, response)) {
        return;
    }

    String paginaActiva = "citas";
    String tituloPagina = "CITAS";
    String subtituloPagina = "Agenda de consultas";

    boolean puedeAgendar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.RECEPCION);
    boolean puedeAtender =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.VETERINARIO);

    String filtro = Util.limpiar(request.getParameter("filtro"));

    if (!filtro.equals("hoy") && !filtro.equals("programadas")) {
        filtro = "todas";
    }

    String[] campos = {"idMascota", "idVeterinario", "fechaHora",
        "motivo", "observaciones"};

    String accion = Util.limpiar(request.getParameter("accion"));
    boolean reenviado = accion.equals("guardar") || accion.equals("editar");

    String idEdicion = reenviado
            ? request.getParameter("id") : request.getParameter("editar");

    boolean editando = puedeAgendar && idEdicion != null
            && idEdicion.matches("\\d{1,9}");

    Map<String, String> d = new HashMap<>();
    List<String[]> mascotas = new ArrayList<>();
    List<String[]> veterinarios = new ArrayList<>();
    List<String[]> citas = new ArrayList<>();
    boolean cargaFallida = false;

    String donde = "";
    String orden = "DESC";

    if (filtro.equals("hoy")) {
        donde = "WHERE CAST(c.FechaHora AS DATE) = CAST(GETDATE() AS DATE) ";
        orden = "ASC";
    } else if (filtro.equals("programadas")) {
        donde = "WHERE c.Estado = 'Programada' ";
        orden = "ASC";
    }

    String sqlLista =
            "SELECT c.IdCita, c.FechaHora, m.IdMascota, m.Nombre, "
            + "m.NombrePropietario, v.NombreCompleto, c.Motivo, c.Estado "
            + "FROM Citas c "
            + "INNER JOIN Mascotas m ON m.IdMascota = c.IdMascota "
            + "INNER JOIN Veterinarios v ON v.IdVeterinario = c.IdVeterinario "
            + donde + "ORDER BY c.FechaHora " + orden;

    try (Connection cn = ConexionDB.getConexion()) {

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdMascota, Nombre, NombrePropietario "
                + "FROM Mascotas WHERE Estado = 1 ORDER BY Nombre");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                mascotas.add(new String[] {
                    String.valueOf(rs.getInt("IdMascota")),
                    rs.getString("Nombre") + " ("
                            + rs.getString("NombrePropietario") + ")"
                });
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdVeterinario, NombreCompleto "
                + "FROM Veterinarios WHERE Estado = 1 "
                + "ORDER BY NombreCompleto");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                veterinarios.add(new String[] {
                    String.valueOf(rs.getInt("IdVeterinario")),
                    rs.getString("NombreCompleto")
                });
            }
        }

        if (reenviado) {

            for (String c : campos) {
                d.put(c, Util.limpiar(request.getParameter(c)));
            }

        } else if (editando) {

            try (PreparedStatement ps = cn.prepareStatement(
                    "SELECT IdMascota, IdVeterinario, FechaHora, Motivo, "
                    + "Observaciones FROM Citas "
                    + "WHERE IdCita = ? AND Estado = 'Programada'")) {

                ps.setInt(1, Integer.parseInt(idEdicion));

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {
                        d.put("idMascota",
                                String.valueOf(rs.getInt("IdMascota")));
                        d.put("idVeterinario",
                                String.valueOf(rs.getInt("IdVeterinario")));
                        d.put("fechaHora", rs.getTimestamp("FechaHora")
                                .toLocalDateTime().withSecond(0)
                                .withNano(0).toString());
                        d.put("motivo", rs.getString("Motivo"));
                        d.put("observaciones",
                                rs.getString("Observaciones"));
                    } else {
                        editando = false;
                    }
                }
            }

        } else {

            String mascotaParam = request.getParameter("mascota");

            if (mascotaParam != null && mascotaParam.matches("\\d{1,9}")) {
                d.put("idMascota", mascotaParam);
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(sqlLista);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                citas.add(new String[] {
                    String.valueOf(rs.getInt("IdCita")),
                    Util.fechaHora(rs.getTimestamp("FechaHora")),
                    String.valueOf(rs.getInt("IdMascota")),
                    rs.getString("Nombre"),
                    rs.getString("NombrePropietario"),
                    rs.getString("NombreCompleto"),
                    rs.getString("Motivo"),
                    rs.getString("Estado")
                });
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar citas", e);
    }

    String mascotaActual = d.get("idMascota");
    String vetActual = d.get("idVeterinario");
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Citas</title>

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
        <%@ include file="/WEB-INF/jspf/mensajes.jspf" %>

        <% if (cargaFallida) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                No se pudieron cargar las citas.
            </div>
        <% } %>

        <% if (puedeAgendar) { %>
        <section class="panel-formulario">

            <h2><%= editando ? "Reprogramar cita" : "Agendar nueva cita" %></h2>
            <p class="nota">
                Los campos con asterisco (*) son obligatorios.
                Cada veterinario necesita al menos 30 minutos entre citas.
            </p>

            <form action="${pageContext.request.contextPath}/CitaServlet"
                  method="POST">

                <input type="hidden" name="accion"
                       value="<%= editando ? "editar" : "guardar" %>">

                <% if (editando) { %>
                    <input type="hidden" name="id"
                           value="<%= Util.esc(idEdicion) %>">
                <% } %>

                <div class="form-grid">

                    <div class="campo-form">
                        <label for="idMascota">Mascota *</label>
                        <select id="idMascota" name="idMascota" required>
                            <option value="">Selecciona</option>
                            <% for (String[] m : mascotas) { %>
                                <option value="<%= m[0] %>"<%= sel(mascotaActual, m[0]) %>>
                                    <%= Util.esc(m[1]) %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="idVeterinario">Veterinario *</label>
                        <select id="idVeterinario" name="idVeterinario" required>
                            <option value="">Selecciona</option>
                            <% for (String[] v : veterinarios) { %>
                                <option value="<%= v[0] %>"<%= sel(vetActual, v[0]) %>>
                                    <%= Util.esc(v[1]) %>
                                </option>
                            <% } %>
                        </select>
                    </div>

                    <div class="campo-form">
                        <label for="fechaHora">Fecha y hora *</label>
                        <input type="datetime-local" id="fechaHora"
                               name="fechaHora" required
                               value="<%= Util.esc(d.get("fechaHora")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="motivo">Motivo *</label>
                        <input type="text" id="motivo" name="motivo"
                               maxlength="250" required
                               value="<%= Util.esc(d.get("motivo")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="observaciones">Observaciones</label>
                        <textarea id="observaciones" name="observaciones"
                                  maxlength="500"><%= Util.esc(d.get("observaciones")) %></textarea>
                    </div>

                </div>

                <div class="form-botones">
                    <button type="submit" class="btn-guardar">
                        <i class="fa-solid fa-calendar-check"></i>
                        <%= editando ? "Guardar cambios" : "Agendar cita" %>
                    </button>

                    <% if (editando) { %>
                        <a class="btn-secundario"
                           href="${pageContext.request.contextPath}/citas.jsp">
                            Cancelar edición
                        </a>
                    <% } %>
                </div>

            </form>
        </section>
        <% } %>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Agenda de citas</h2>
                    <p>Consulta, atiende o cancela las citas</p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarCita"
                           placeholder="Buscar cita..."
                           onkeyup="filtrarTabla('buscarCita', 'tablaCitas')">
                </div>
            </div>

            <div class="filtros">
                <a href="${pageContext.request.contextPath}/citas.jsp"<%= filtro.equals("todas") ? " class=\"activo\"" : "" %>>Todas</a>
                <a href="${pageContext.request.contextPath}/citas.jsp?filtro=hoy"<%= filtro.equals("hoy") ? " class=\"activo\"" : "" %>>Hoy</a>
                <a href="${pageContext.request.contextPath}/citas.jsp?filtro=programadas"<%= filtro.equals("programadas") ? " class=\"activo\"" : "" %>>Programadas</a>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaCitas">
                    <thead>
                        <tr>
                            <th>Fecha y hora</th>
                            <th>Mascota</th>
                            <th>Propietario</th>
                            <th>Veterinario</th>
                            <th>Motivo</th>
                            <th>Estado</th>
                            <th>Acciones</th>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (citas.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="7" class="sin-registros">
                                <i class="fa-solid fa-calendar-xmark"></i>
                                No hay citas para mostrar.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] c : citas) {
                           boolean programada = c[7].equals("Programada"); %>
                        <tr>
                            <td><strong><%= Util.esc(c[1]) %></strong></td>
                            <td>
                                <a href="${pageContext.request.contextPath}/mascota_detalle.jsp?id=<%= c[2] %>">
                                    <%= Util.esc(c[3]) %>
                                </a>
                            </td>
                            <td><%= Util.esc(c[4]) %></td>
                            <td><%= Util.esc(c[5]) %></td>
                            <td><%= Util.esc(c[6]) %></td>
                            <td><span class="estado <%= c[7].toLowerCase() %>"><%= Util.esc(c[7]) %></span></td>
                            <td>
                                <div class="acciones">
                                <% if (programada && puedeAtender) { %>
                                    <form action="${pageContext.request.contextPath}/CitaServlet"
                                          method="POST">
                                        <input type="hidden" name="accion" value="atender">
                                        <input type="hidden" name="id" value="<%= c[0] %>">
                                        <button type="submit" class="btn-accion atender"
                                                title="Marcar como atendida">
                                            <i class="fa-solid fa-check"></i>
                                        </button>
                                    </form>
                                <% } %>
                                <% if (programada && puedeAgendar) { %>
                                    <a class="btn-accion editar" title="Reprogramar"
                                       href="${pageContext.request.contextPath}/citas.jsp?editar=<%= c[0] %>">
                                        <i class="fa-solid fa-pen"></i>
                                    </a>
                                    <form action="${pageContext.request.contextPath}/CitaServlet"
                                          method="POST"
                                          onsubmit="return confirmar('¿Cancelar esta cita?')">
                                        <input type="hidden" name="accion" value="cancelar">
                                        <input type="hidden" name="id" value="<%= c[0] %>">
                                        <button type="submit" class="btn-accion eliminar"
                                                title="Cancelar cita">
                                            <i class="fa-solid fa-ban"></i>
                                        </button>
                                    </form>
                                <% } %>
                                </div>
                            </td>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

    </main>

</div>

<script src="${pageContext.request.contextPath}/js/app.js"></script>

</body>
</html>
