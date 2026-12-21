<?php
/**
 * EpitaCorp : habillage de la messagerie web (couleurs, polices, page de connexion).
 * Ne modifie aucun comportement de Roundcube.
 */
class epitacorp extends rcube_plugin
{
    public $task = '.*';

    public function init()
    {
        $this->include_stylesheet('epitacorp.css');
    }
}
