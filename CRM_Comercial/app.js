const express = require('express');

const app = express();

app.set('view engine', 'ejs');

app.use(express.static('public'));

app.get('/', (req, res) => {
    res.render('index');
});

app.get('/clientes', (req, res) => {
    res.render('clientes/index');
});

app.get('/oportunidades', (req, res) => {
    res.render('oportunidades/index');
});

app.get('/actividades', (req, res) => {
    res.render('actividades/index');
});

app.get('/reportes', (req, res) => {
    res.render('reportes/index');
});

const PORT = 3000;

app.listen(PORT, () => {
    console.log(`Servidor iniciado en puerto ${PORT}`);
});