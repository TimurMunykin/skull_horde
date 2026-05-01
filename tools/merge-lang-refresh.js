import fs from 'node:fs';

const [oldTranslatedPath, newBasePath, outputPath] = process.argv.slice(2);

if (!oldTranslatedPath || !newBasePath || !outputPath) {
  console.error('Usage: node tools/merge-lang-refresh.js <old-translated.lua> <new-base.lua> <output.lua>');
  process.exit(1);
}

function collectEnglishValues(text) {
  const lines = text.split('\n');
  const map = new Map();
  let currentKey = null;

  for (const line of lines) {
    const keyMatch = line.match(/^\s*([a-zA-Z0-9_]+)\s*=\s*\{/);
    if (keyMatch) {
      currentKey = keyMatch[1];
      continue;
    }

    if (currentKey) {
      const enMatch = line.match(/^(\s*en = ")([\s\S]*?)(",?)$/);
      if (enMatch) {
        map.set(currentKey, enMatch[2]);
      }
    }
  }

  return map;
}

function replaceEnglishValues(text, replacements) {
  const lines = text.split('\n');
  let currentKey = null;

  for (let index = 0; index < lines.length; index += 1) {
    const keyMatch = lines[index].match(/^\s*([a-zA-Z0-9_]+)\s*=\s*\{/);
    if (keyMatch) {
      currentKey = keyMatch[1];
      continue;
    }

    if (!currentKey || !replacements.has(currentKey)) {
      continue;
    }

    const enMatch = lines[index].match(/^(\s*en = ")([\s\S]*?)(",?)$/);
    if (enMatch) {
      lines[index] = `${enMatch[1]}${replacements.get(currentKey)}${enMatch[3]}`;
    }
  }

  return lines.join('\n');
}

const oldTranslated = fs.readFileSync(oldTranslatedPath, 'utf8');
const newBase = fs.readFileSync(newBasePath, 'utf8');
const replacements = collectEnglishValues(oldTranslated);

// Newly added or renamed keys in the updated game version.
replacements.set('credits_community_localisation_contributors', 'Участники локализации от сообщества');
replacements.set('end_run_old', 'Завершить забег');
replacements.set('end_run_confirm_old', 'Да, завершить забег');
replacements.set('input_banish', 'Изгнать');
replacements.set('input_item_info', 'Информация о предмете');
replacements.set('item_frayed_noose', 'Изношенная петля');
replacements.set('item_slippery', 'Скользкий');
replacements.set('item_smoke', 'Дым');
replacements.set('max_items', 'Макс:');
replacements.set('run_end_stat_cost', 'Потрачено дукатов');
replacements.set('run_end_stat_damage_dealt', 'Нанесённый урон');
replacements.set('run_end_stat_damage_received', 'Полученный урон');
replacements.set('run_end_stat_deaths', 'Смерти');
replacements.set('run_end_stat_dps', 'Урон в секунду');
replacements.set('run_end_stat_kills', 'Убийства');
replacements.set('settings_gamma', 'Гамма');
replacements.set('settings_post_boss_cleanup', 'Побеждать оставшихся врагов после босса');
replacements.set('settings_post_boss_cleanup_explainer', 'Если включено, после победы над боссом нужно добить врагов, оставшихся на карте. Если выключено, забег заканчивается сразу.');
replacements.set('skill_tree_reset_single_skill', 'Сбросить этот навык');
replacements.set('stat_name_evasion', 'Уклонение <img=damage_icon:icon_dodge,icon_size/>');
replacements.set('stat_description_evasion', 'Изменяет шанс уклонения юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на юнитов с высоким уклонением. Эффект уменьшается по мере роста уклонения.');
replacements.set('stat_name_tag_evasion', 'Уклонение <img=damage_icon:icon_dodge,icon_size/>');
replacements.set('stat_description_tag_evasion', 'Изменяет шанс уклонения юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на юнитов с высоким уклонением. Эффект уменьшается по мере роста уклонения.');
replacements.set('stat_name_enemy_evasion', 'Уклонение врага <img=damage_icon:icon_dodge,icon_size/>');
replacements.set('stat_description_enemy_evasion', 'Изменяет шанс уклонения вражеского юнита, повышая его базовое уклонение и фиксированные бонусы. Сильнее действует на врагов с высоким уклонением. Эффект уменьшается по мере роста уклонения.');
replacements.set('stat_name_bonus_evasion_if_low_health', 'Дополнительное уклонение при низком здоровье');
replacements.set('stat_name_chained_max_health_multiplier', 'Множитель здоровья в цепи');
replacements.set('stat_description_chained_max_health_multiplier', 'Повышает максимальное здоровье, пока юнит находится в цепи с союзниками.');
replacements.set('stat_name_dodging_killing_blow_weakens_attacker', 'Смертельный удар, которого удалось избежать, ослабляет атакующего');
replacements.set('threat_glitched', 'Сбой');

const merged = replaceEnglishValues(newBase, replacements);
fs.writeFileSync(outputPath, merged);
