# Arcanum Infinitum: The Omniversal Chronicles

## Visão Geral do Projeto

**Arcanum Infinitum** é um RPG épico que se desenrola através de 13 Planos de Existência, onde os jogadores exploram um multiverso infinito, dominam magia arcana, enfrentam inimigos em combate tático por turnos e desvendam mistérios cósmicos.

### Informações Técnicas

- **Engine:** Godot 4.7
- **Gênero:** RPG / Aventura / Estratégia
- **Perspectiva:** Top-down / Isométrica
- **Sistema de Combate:** Tático por Turnos
- **Público-alvo:** Jogadores de RPG que buscam profundidade narrativa e mecânicas complexas

---

## Estrutura do Projeto

```
ArcanumInfinitum/
├── project.godot              # Configuração principal do projeto Godot 4.7
├── icon.svg                   # Ícone do jogo
├── addons/                    # Plugins e extensões do Godot
├── assets/
│   ├── audio/                 # Músicas, SFX, ambientação
│   ├── fonts/                 # Fontes personalizadas
│   └── sprites/               # Sprites 2D e texturas
├── data/
│   ├── world/                 # Dados dos locais e planos
│   ├── npcs/                  # Dados de NPCs
│   ├── items/                 # Definição de itens
│   ├── spells/                # Definição de magias
│   └── quests/                # Dados de missões (JSON)
├── scenes/
│   ├── ui/                    # Interfaces de usuário
│   │   └── main_menu.tscn     # Menu principal
│   ├── combat/                # Cenas de combate
│   ├── exploration/           # Cenas de exploração
│   └── cutscenes/             # Cinemáticas
├── scripts/
│   ├── core/                  # Sistemas centrais (Singletons)
│   │   ├── game_manager.gd    # Gerenciador principal do jogo
│   │   ├── world_manager.gd   # Gerencia os 13 planos
│   │   ├── save_manager.gd    # Sistema de save/load
│   │   └── audio_manager.gd   # Sistema de áudio
│   ├── entities/
│   │   ├── player/            # Scripts do jogador
│   │   ├── npcs/              # Scripts de NPCs
│   │   └── enemies/           # Scripts de inimigos
│   ├── systems/               # Sistemas de jogo
│   │   ├── combat/
│   │   │   └── combat_manager.gd
│   │   ├── magic/
│   │   │   └── magic_manager.gd
│   │   ├── dialogue/
│   │   │   └── dialogue_manager.gd
│   │   ├── economy/
│   │   │   └── economy_manager.gd
│   │   └── quest/
│   │       └── quest_manager.gd
│   └── utils/                 # Utilitários e helpers
└── resources/
    ├── translations/          # Localização (i18n)
    └── config/                # Configurações adicionais
```

---

## Os 13 Planos de Existência

1. **Material Plane** - Reino físico onde mortais habitam
2. **Ethereal Plane** - Reino nebuloso de espíritos e ecos
3. **Shadow Plane** - Reflexo sombrio do Plano Material
4. **Elemental Plane of Fire** - Inferno de chamas eternas
5. **Elemental Plane of Water** - Oceano infinito de água pura
6. **Elemental Plane of Earth** - Reino de pedra, cristal e metal
7. **Elemental Plane of Air** - Céu infinito de ventos e nuvens
8. **Celestial Plane** - Reino divino de anjos e deidades
9. **Fiendish Plane** - Reino abissal de demônios e diabos
10. **Astral Plane** - Vazio prateado conectando todos os planos
11. **Temporal Plane** - Reino onde o tempo flui imprevisivelmente
12. **Dream Plane** - Subconsciente coletivo de seres sonhadores
13. **The Void** - Espaço vazio entre toda existência

---

## Sistemas Principais Implementados

### ✅ Core Systems
- **GameManager**: Controle de estado do jogo, transições de cena, inicialização
- **WorldManager**: Geração procedural de locais, gerenciamento dos 13 planos
- **SaveManager**: Sistema de save/load com múltiplos slots, auto-save
- **AudioManager**: Música, SFX, sons ambientes com fade e controle de volume

### ✅ Sistemas de Jogo
- **CombatManager**: Combate tático por turnos com iniciativa, ações e IA
- **MagicManager**: 13 escolas de magia, sistema de feitiços, efeitos
- **DialogueManager**: Diálogos ramificados, escolhas do jogador, condições
- **EconomyManager**: Moedas múltiplas, comerciantes, preços dinâmicos
- **QuestManager**: Missões, cadeias de quests, objetivos, recompensas

---

## Próximos Passos de Desenvolvimento

### Fase 1: Fundações (Completado ✓)
- [x] Estrutura do projeto Godot 4.7
- [x] Sistema de autoloads/singletons
- [x] Gerenciadores principais
- [x] Configuração de input e camadas

### Fase 2: Entidades e Personagens
- [ ] PlayerController (movimentação, stats, inventory)
- [ ] Sistema de classes e raças
- [ ] NPCs com comportamentos
- [ ] Inimigos com IA variada

### Fase 3: Conteúdo
- [ ] Assets visuais (sprites, tilesets)
- [ ] Banco de dados de itens completo
- [ ] Áudio (músicas, efeitos sonoros)
- [ ] Diálogos escritos para NPCs

### Fase 4: UI/UX
- [ ] Interface de combate
- [ ] Inventário e equipamento
- [ ] Telas de diálogo
- [ ] Menu de pausa e configurações

### Fase 5: Polimento
- [ ] Efeitos visuais (partículas, shaders)
- [ ] Balanceamento de gameplay
- [ ] Testes e bug fixing
- [ ] Otimização de performance

---

## Como Executar

1. **Instale o Godot 4.7** (ou versão compatível)
2. **Abra o projeto**: 
   - Inicie o Godot
   - Clique em "Import"
   - Navegue até `project.godot` na pasta `ArcanumInfinitum`
3. **Execute a cena principal**:
   - A cena inicial está configurada como `res://scenes/ui/main_menu.tscn`
   - Pressione F5 para rodar

---

## Controles Padrão

| Ação | Tecla |
|------|-------|
| Mover | WASD / Setas |
| Interagir | E |
| Cancelar/Voltar | ESC |
| Selecionar | Enter / Espaço |
| Próximo Diálogo | Enter / Espaço |

---

## Contribuição

Este projeto segue as melhores práticas de desenvolvimento Godot:
- GDScript tipado quando possível
- Singletons para sistemas globais
- Separação clara entre dados e lógica
- Sinais para comunicação entre sistemas

---

## Licença

© 2024 Arcanum Infinitum Development Team. Todos os direitos reservados.

---

## Contato e Suporte

Para mais informações sobre o desenvolvimento, consulte a documentação interna ou entre em contato com a equipe de desenvolvimento.
