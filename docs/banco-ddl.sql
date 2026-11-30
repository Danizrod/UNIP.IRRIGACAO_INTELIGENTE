-- DDL do banco da bancada de irrigação inteligente (PostgreSQL 17).
-- Extraído do banco em execução com pg_dump --schema-only em 30/11/2026.
-- Origem versionada: infra/postgres/001-schema.sql, 003-control.sql e 004-multivessel.sql (aplicados por tools/migrate.py).
-- Somente estrutura: sem dados, donos, permissões ou credenciais.

-- Name: command_events; Type: TABLE

CREATE TABLE public.command_events (
    event_id uuid NOT NULL,
    command_id uuid NOT NULL,
    occurred_at timestamp with time zone NOT NULL,
    status text NOT NULL,
    payload jsonb NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL
);

-- Name: command_outbox; Type: TABLE

CREATE TABLE public.command_outbox (
    command_id uuid NOT NULL,
    published_at timestamp with time zone,
    attempts integer DEFAULT 0 NOT NULL
);

-- Name: commands; Type: TABLE

CREATE TABLE public.commands (
    command_id uuid NOT NULL,
    device_id text NOT NULL,
    source text NOT NULL,
    issued_at timestamp with time zone NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    status text DEFAULT 'queued'::text NOT NULL,
    payload jsonb NOT NULL
);

-- Name: control_configs; Type: TABLE

CREATE TABLE public.control_configs (
    device_id text NOT NULL,
    payload jsonb NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- Name: controller_cursor; Type: TABLE

CREATE TABLE public.controller_cursor (
    device_id text NOT NULL,
    last_context text DEFAULT ''::text NOT NULL
);

-- Name: decisions; Type: TABLE

CREATE TABLE public.decisions (
    request_id uuid NOT NULL,
    device_id text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    payload jsonb NOT NULL
);

-- Name: interventions; Type: TABLE

CREATE TABLE public.interventions (
    intervention_id uuid NOT NULL,
    device_id text NOT NULL,
    experiment_id text NOT NULL,
    unit_id text NOT NULL,
    kind text NOT NULL,
    status text NOT NULL,
    started_at timestamp with time zone NOT NULL,
    ended_at timestamp with time zone,
    payload jsonb NOT NULL
);

-- Name: local_cycle_events; Type: TABLE

CREATE TABLE public.local_cycle_events (
    event_id uuid NOT NULL,
    command_id uuid NOT NULL,
    device_id text NOT NULL,
    occurred_at timestamp with time zone NOT NULL,
    status text NOT NULL,
    payload jsonb NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL
);

-- Name: predictions; Type: TABLE

CREATE TABLE public.predictions (
    prediction_id uuid NOT NULL,
    device_id text NOT NULL,
    predicted_at timestamp with time zone NOT NULL,
    payload jsonb NOT NULL
);

-- Name: rejected_messages; Type: TABLE

CREATE TABLE public.rejected_messages (
    rejection_id bigint NOT NULL,
    topic text NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL,
    reason text NOT NULL,
    payload bytea NOT NULL
);

-- Name: rejected_messages_rejection_id_seq; Type: SEQUENCE

CREATE SEQUENCE public.rejected_messages_rejection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

-- Name: rejected_messages_rejection_id_seq; Type: SEQUENCE OWNED BY

ALTER SEQUENCE public.rejected_messages_rejection_id_seq OWNED BY public.rejected_messages.rejection_id;

-- Name: telemetry; Type: TABLE

CREATE TABLE public.telemetry (
    device_id text NOT NULL,
    message_id uuid NOT NULL,
    collected_at timestamp with time zone NOT NULL,
    received_at timestamp with time zone DEFAULT now() NOT NULL,
    experiment_id text NOT NULL,
    unit_id text NOT NULL,
    treatment text NOT NULL,
    source text NOT NULL,
    sensor_valid boolean NOT NULL,
    soil_index double precision,
    payload jsonb NOT NULL,
    CONSTRAINT telemetry_soil_index_check CHECK (((soil_index >= (0)::double precision) AND (soil_index <= (100)::double precision))),
    CONSTRAINT telemetry_source_check CHECK ((source = ANY (ARRAY['physical'::text, 'simulation'::text]))),
    CONSTRAINT telemetry_treatment_check CHECK ((treatment = ANY (ARRAY['T1'::text, 'T2'::text, 'T3'::text])))
);

-- Name: rejected_messages rejection_id; Type: DEFAULT

ALTER TABLE ONLY public.rejected_messages ALTER COLUMN rejection_id SET DEFAULT nextval('public.rejected_messages_rejection_id_seq'::regclass);

-- Name: command_events command_events_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.command_events
    ADD CONSTRAINT command_events_pkey PRIMARY KEY (event_id);

-- Name: command_outbox command_outbox_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.command_outbox
    ADD CONSTRAINT command_outbox_pkey PRIMARY KEY (command_id);

-- Name: commands commands_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.commands
    ADD CONSTRAINT commands_pkey PRIMARY KEY (command_id);

-- Name: controller_cursor controller_cursor_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.controller_cursor
    ADD CONSTRAINT controller_cursor_pkey PRIMARY KEY (device_id);

-- Name: decisions decisions_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.decisions
    ADD CONSTRAINT decisions_pkey PRIMARY KEY (request_id);

-- Name: interventions interventions_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.interventions
    ADD CONSTRAINT interventions_pkey PRIMARY KEY (intervention_id);

-- Name: local_cycle_events local_cycle_events_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.local_cycle_events
    ADD CONSTRAINT local_cycle_events_pkey PRIMARY KEY (event_id);

-- Name: predictions predictions_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.predictions
    ADD CONSTRAINT predictions_pkey PRIMARY KEY (prediction_id);

-- Name: rejected_messages rejected_messages_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.rejected_messages
    ADD CONSTRAINT rejected_messages_pkey PRIMARY KEY (rejection_id);

-- Name: telemetry telemetry_pkey; Type: CONSTRAINT

ALTER TABLE ONLY public.telemetry
    ADD CONSTRAINT telemetry_pkey PRIMARY KEY (device_id, message_id);

-- Name: commands_context; Type: INDEX

CREATE INDEX commands_context ON public.commands USING btree (device_id, ((payload ->> 'experiment_id'::text)), ((payload ->> 'unit_id'::text)), issued_at);

-- Name: commands_device_time; Type: INDEX

CREATE INDEX commands_device_time ON public.commands USING btree (device_id, issued_at);

-- Name: control_configs_context; Type: INDEX

CREATE UNIQUE INDEX control_configs_context ON public.control_configs USING btree (device_id, ((payload ->> 'experiment_id'::text)), ((payload ->> 'unit_id'::text)));

-- Name: local_cycle_device_time; Type: INDEX

CREATE INDEX local_cycle_device_time ON public.local_cycle_events USING btree (device_id, occurred_at);

-- Name: telemetry_experiment_time; Type: INDEX

CREATE INDEX telemetry_experiment_time ON public.telemetry USING btree (experiment_id, source, collected_at);

-- Name: telemetry_unit_time; Type: INDEX

CREATE INDEX telemetry_unit_time ON public.telemetry USING btree (device_id, experiment_id, unit_id, source, collected_at);

-- Name: command_events command_events_command_id_fkey; Type: FK CONSTRAINT

ALTER TABLE ONLY public.command_events
    ADD CONSTRAINT command_events_command_id_fkey FOREIGN KEY (command_id) REFERENCES public.commands(command_id);

-- Name: command_outbox command_outbox_command_id_fkey; Type: FK CONSTRAINT

ALTER TABLE ONLY public.command_outbox
    ADD CONSTRAINT command_outbox_command_id_fkey FOREIGN KEY (command_id) REFERENCES public.commands(command_id);
