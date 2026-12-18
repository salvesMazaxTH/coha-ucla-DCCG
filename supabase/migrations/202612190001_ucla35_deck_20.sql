-- Preserves existing draft rows; apply after 202612180001_decks_ucla35.sql.
begin;

create or replace function public.ucla35_valid_deck_content(deck jsonb)
returns boolean
language plpgsql immutable strict
set search_path = ''
as $$
declare
  cards jsonb;
  domains jsonb;
begin
  if jsonb_typeof(deck) <> 'object' then return false; end if;
  if exists (select 1 from jsonb_object_keys(deck) as k(key)
             where k.key not in ('cards','domains','description','featured')) then return false; end if;
  cards := deck -> 'cards';
  domains := deck -> 'domains';
  if jsonb_typeof(cards) is distinct from 'array'
     or jsonb_typeof(domains) is distinct from 'array' then return false; end if;
  -- Drafts may be incomplete. Match play still requires 20 legal cards and 1–2 domains.
  return jsonb_array_length(cards) <= 20
    and jsonb_array_length(domains) <= 2
    and not exists (
      select 1 from jsonb_array_elements(cards) as c(card)
      where jsonb_typeof(c.card) <> 'string' or (c.card #>> '{}') !~ '^[a-z0-9_]{1,90}$'
    )
    -- Catalogue rarity snapshot: keep these ID sets synced when card rarities change.
    and not exists (
      select 1 from jsonb_array_elements_text(cards) as c(id)
      group by c.id
      having count(*) > case when c.id in (
        'akane', 'alderion_arauto_da_primavera', 'aldren_bastiao_dos_vivos', 'alexa_neruvya', 'alexa_neruvya_mar_mae', 'alexa_neruvya_primordial',
        'aren_marevoth', 'avarik', 'avarion', 'azkharon', 'barao_estrondoso', 'blyskartri',
        'bob_veyr', 'brontharax', 'bruce', 'bruno', 'cassian', 'cassian_garras',
        'cryo_hulglack', 'dlorafya', 'drake', 'drex', 'elias_cross', 'elias_oraculo',
        'eryon', 'erys', 'esther', 'farkoveth', 'fulgurvoltz', 'gabluro_dragao_vigario',
        'gorvakharr', 'gryskarchu', 'helena', 'hermes_pragueiro', 'hikari', 'irina_lancachamas',
        'isarelis', 'istrava_voz_do_pacto', 'ivan_ignisar', 'ivan_ignisar_primordial', 'jack', 'jack_veyr',
        'jeff', 'jovahr', 'julian', 'kael_drath_vulcano', 'kai', 'kazeminus',
        'lady_vultrixana', 'lana', 'layla', 'layla_veyr', 'leone_daverio', 'liam_tornagron',
        'liam_tornagron_primordial', 'lord_of_the_shadowflame', 'lorde_alwyn_severyn', 'lucian_mortasa', 'lucian_mortasa_primordial', 'lucien',
        'magni', 'mali_magarc', 'mali_magarc_primordial', 'marcos', 'mefi_urdim', 'mirela_vance',
        'morakhan', 'myrra', 'naelthos', 'naelys', 'neraqa', 'nerithia',
        'nesra_ladra_de_juramentos', 'nicanor', 'nicanor_lobo', 'nythera', 'o_arquivista', 'oswald',
        'otavio_rebite_quente', 'phaedra', 'princesa_wanessa', 'rai_emofitir', 'rai_emofitir_dissolvido', 'rai_imortal_imperfeito',
        'rakhana', 'ralia', 'raveld_principe_da_vigilia', 'ronan', 'ronan_alado', 'rusco',
        'ryeskarone', 'sabrina', 'saraya_kovan', 'sebastian_ignis', 'sengoku', 'seraphina_vesper',
        'serene', 'seymour', 'sofi_awikgnos', 'soren', 'sven', 'teyran',
        'thalvaressa', 'tharox', 'theopetra', 'thorson', 'thorwells', 'tony_raiturus',
        'tony_raiturus_primordial', 'torren', 'tox_vipranna', 'tyren', 'ur_khenaathem', 'uriel',
        'vael', 'vaelor_valkaitor', 'vardem', 'vespera_rainha_das_mandibulas', 'victoria', 'viktor_rex',
        'vincent_morvane', 'viprax', 'voltexz', 'vorn_omega', 'vulnara', 'wanessa_tempesfrost',
        'weyne', 'yresa_petronika', 'yresa_petronika_primordial', 'ysvane', 'yuki', 'zophirox',
        'zulmira_ferro_velho'
      ) then 1 else 2 end
    )
    and (select count(*) from jsonb_array_elements_text(cards) as c(id) where c.id in (
        'a_anfitria', 'a_fotocopiadora_primordial', 'a_porteira_do_impossivel', 'a_vagante_sombria', 'adestradora_regina_tavares', 'agiota_das_nuvens',
        'akane', 'alderion_arauto_da_primavera', 'aldren_bastiao_dos_vivos', 'alexa_neruvya', 'alexa_neruvya_mar_mae', 'alexa_neruvya_primordial',
        'anciao_do_primeiro_bosque', 'apolinario_costura_ossadas', 'arauto_repeteco', 'aren_marevoth', 'augusto', 'avarik',
        'avarion', 'ayra_e_cinzagarra', 'azkharon', 'baltazar', 'barao_estrondoso', 'basilio_regente_das_bandeiras',
        'berengar_voss', 'blyskartri', 'bob_veyr', 'bola_de_neve', 'brann_guardiao_dos_cervos', 'brontharax',
        'bruce', 'bruno', 'camara_de_extase', 'carneiro_das_copas', 'cassian', 'cassian_garras',
        'ceifador_do_ultimo_toque', 'cheia_da_primavera', 'coagulhao', 'contador_exagerado', 'cornelia_aldrovane', 'cryo_hulglack',
        'cumulonimbra', 'david_ruina_dos_titas', 'desacordo_tri_uno', 'dlorafya', 'dona_gertrudes_fura_fila', 'dona_marta_a_morte',
        'dona_ribomba', 'dragao_do_sino_partido', 'drake', 'drex', 'elias_cross', 'elias_oraculo',
        'ellen_veyr', 'eryon', 'erys', 'esporas_do_rei_exangue', 'esther', 'farkoveth',
        'fragmento_de_rai_emofitir', 'fulgurvoltz', 'gabluro_dragao_vigario', 'gobtur_rei_do_ouro', 'gorvakharr', 'gra_montadora_nina',
        'grande_bola_de_neve', 'gryskarchu', 'hank_coleira_dura', 'helena', 'hermes_pragueiro', 'hikari',
        'interdicao_de_obra', 'irina_lancachamas', 'isarelis', 'istrava_voz_do_pacto', 'ivan_ignisar', 'ivan_ignisar_primordial',
        'ivran_memoria_dos_caminhos', 'jack', 'jack_veyr', 'jardim_da_cacada', 'jeff', 'jovahr',
        'julian', 'kael_drath_vulcano', 'kai', 'karuun', 'kazeminus', 'ladeira_abaixo_e_sem_freio',
        'lady_vultrixana', 'lana', 'layla', 'layla_veyr', 'leone_daverio', 'leviata',
        'liam_tornagron', 'liam_tornagron_primordial', 'lord_of_the_shadowflame', 'lorde_alwyn_severyn', 'lucian_mortasa', 'lucian_mortasa_primordial',
        'lucien', 'machado_duas_alvoradas', 'maga_da_nevasca', 'magni', 'mali_magarc', 'mali_magarc_primordial',
        'marcos', 'maressa_regente_do_brado', 'margazao', 'maria_helena', 'maura_chave_de_raio', 'mavrena_da_lua_rubra',
        'mefi_urdim', 'mirela_vance', 'morakhan', 'myrra', 'naelthos', 'naelys',
        'naira_raiz_do_trovao', 'neraqa', 'neraxia_flor_do_ultimo_suspiro', 'nerithia', 'nesra_ladra_de_juramentos', 'nicanor',
        'nicanor_lobo', 'nicolas', 'nythera', 'o_arquivista', 'o_inventariante', 'o_sol_de_fuligem',
        'odran_confessor_de_sangue', 'ossuario_sem_fundo', 'osverian_tesselbuck', 'oswald', 'otavio', 'otavio_rebite_quente',
        'ottilia_varnholt', 'phaedra', 'princesa_wanessa', 'prior_do_cerne', 'rai_emofitir', 'rai_emofitir_dissolvido',
        'rai_imortal_imperfeito', 'raiz_mae_do_dossel', 'rakhana', 'ralia', 'raveld_principe_da_vigilia', 'regente_de_asa_engomada',
        'rei_oghrush_vermelho', 'ronan', 'ronan_alado', 'rusco', 'ryeskarone', 'sabrina',
        'samantha', 'saraya_kovan', 'scamarlate_violeta', 'sebastian_ignis', 'sengoku', 'seraphina_vesper',
        'serene', 'seu_toninho_carrocinha', 'seymour', 'sivara_arauta_da_primeira_estrela', 'sofi_awikgnos', 'soren',
        'sven', 'sylvar_cerne_andante', 'tecnomante', 'teyran', 'thalvaressa', 'tharox',
        'theopetra', 'thorson', 'thorwells', 'tony_raiturus', 'tony_raiturus_primordial', 'torren',
        'tox_vipranna', 'trovoraz_da_mata', 'tyren', 'ur_khenaathem', 'uriel', 'vael',
        'vaelor_valkaitor', 'vardem', 'varkhess_o_implacavel', 'velmira_curadora_do_acervo', 'veska_loba_do_subsolo_real', 'vespera_rainha_das_mandibulas',
        'victoria', 'vidal', 'viktor_rex', 'vincent_morvane', 'viprax', 'voltexz',
        'vorn_omega', 'vulnara', 'wanessa_tempesfrost', 'weyne', 'yresa_petronika', 'yresa_petronika_primordial',
        'ysvane', 'yuki', 'zaza_fuzue', 'zophirox', 'zulmira_ferro_velho'
    )) <= 12
    and not exists (
      select 1 from jsonb_array_elements(domains) as d(domain)
      where jsonb_typeof(d.domain) <> 'string'
        or (d.domain #>> '{}') not in ('furia','fluxo','tormenta','devocao','natureza','montanha','trevas')
    )
    and (select count(distinct d.domain) from jsonb_array_elements(domains) as d(domain)) = jsonb_array_length(domains)
    and (not (deck ? 'description') or (jsonb_typeof(deck -> 'description') = 'string' and char_length(deck ->> 'description') <= 2000))
    and (not (deck ? 'featured') or (jsonb_typeof(deck -> 'featured') = 'string' and cards ? (deck ->> 'featured')));
end;
$$;

notify pgrst, 'reload schema';
commit;
