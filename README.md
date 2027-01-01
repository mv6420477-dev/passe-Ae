# Passea Aê — estrutura inicial

Projeto web em HTML, CSS, JavaScript ES Modules e Supabase. Inclui página pública, cadastro/login, painel de tutor, painel de passeador, painel administrativo e SQL com tabelas e políticas RLS.

## 1. Criar e configurar o Supabase
1. Crie um projeto em https://supabase.com.
2. Abra **SQL Editor** e execute todo o conteúdo de `sql/schema.sql`.
3. Em **Authentication > URL Configuration**, configure a Site URL para a URL onde o site será publicado. Durante testes locais, use a URL do servidor local.
4. Em **Project Settings > API**, copie Project URL e a chave pública `anon` (ou publishable key) para `js/config.js`.
5. Nunca use a chave `service_role` no frontend, GitHub ou navegador.

## 2. Criar o primeiro administrador
1. Cadastre sua própria conta em `cadastro.html` (pode criar como tutor inicialmente).
2. No Supabase, abra **SQL Editor** e execute `select id, email from auth.users;`.
3. Copie o UUID da sua conta e execute: `update public.profiles set role='admin' where id='SEU-UUID';`.
4. Saia e entre novamente. O login redirecionará para `admin.html`.

Não existe cadastro público de administrador. A criação de contas pela tela pública permite apenas tutor ou passeador. O trigger e as políticas RLS protegem os campos de privilégio.

## 3. Rodar no VS Code
Não abra as páginas com `file://`. Instale a extensão **Live Server** no VS Code, abra `index.html` com **Open with Live Server** e use a URL local exibida. Como os scripts usam módulos ES, é necessário um servidor HTTP.

## 4. Fluxo atual
- Cadastro cria usuário no Supabase Auth e o trigger cria o perfil.
- Login redireciona conforme a função da conta.
- Tutor cadastra cães, vê passeadores aprovados e cria solicitação de passeio.
- Passeador edita apresentação/bairros e aceita ou recusa pedidos.
- Admin aprova/bloqueia passeadores, altera função de usuário e visualiza agendamentos.
- Valores cadastrados no fluxo: 30 min = R$ 44,99; 60 min = R$ 49,99.

## 5. Limitações e próximos incrementos
Esta é uma base funcional inicial, não uma plataforma pronta para operação comercial. O agendamento usa um prompt simples; ainda faltam calendário de disponibilidade, prevenção de conflito de horários, pagamento online, notificações, avaliações, upload de fotos, termos/privacidade e auditoria administrativa. O pacote mensal de 8 passeios (R$ 249,99) está exibido na página inicial, mas ainda não possui fluxo de compra/controle de créditos. Antes de atender clientes, teste todas as políticas RLS com contas separadas de tutor, passeador e administrador e revise os processos de segurança e privacidade.

## Estrutura
- `index.html` — página inicial
- `login.html`, `cadastro.html` — autenticação
- `painel-tutor.html` — cães, busca e solicitações
- `painel-passeador.html` — perfil e solicitações recebidas
- `admin.html` — administração
- `css/style.css` — identidade visual responsiva
- `js/` — integração Supabase e lógica de cada página
- `sql/schema.sql` — tabelas, trigger e políticas RLS
